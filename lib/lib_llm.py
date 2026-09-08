import json
import os
import urllib.error
import urllib.request

GEMINI_API_BASE = 'https://generativelanguage.googleapis.com/v1beta'


def _require_env(name):
    value = os.environ.get(name, '')
    if not value:
        raise RuntimeError(f'Set {name} to use this LLM provider')
    return value


def _post_json(url, payload, headers):
    data = json.dumps(payload).encode('utf-8')
    req = urllib.request.Request(
        url,
        data,
        {'Content-Type': 'application/json', **headers},
        method='POST'
    )
    try:
        with urllib.request.urlopen(req) as response:
            return json.loads(response.read().decode('utf-8'))
    except urllib.error.HTTPError as exc:
        body = exc.read().decode('utf-8', errors='replace')
        if len(body) > 4000:
            body = body[:4000] + '...'
        raise RuntimeError(
            f'HTTP POST failed for {url}: {exc.code} {exc.reason}; {body}'
        ) from exc


def _model_path(model):
    model = str(model)
    return model if model.startswith('models/') else f'models/{model}'


def openrouter_chat(model, prompt, max_tokens, effort):
    key = _require_env('OPENROUTER_API_KEY')
    response = _post_json(
        'https://openrouter.ai/api/v1/chat/completions',
        {
            'model': model,
            'messages': [{'role': 'user', 'content': prompt}],
            'max_tokens': max_tokens,
            'reasoning': {'effort': effort}
        },
        {'Authorization': 'Bearer ' + key}
    )
    return response['choices'][0]['message']['content']


def openrouter_embed(model, text):
    key = _require_env('OPENROUTER_API_KEY')
    response = _post_json(
        'https://openrouter.ai/api/v1/embeddings',
        {
            'model': model,
            'input': text
        },
        {'Authorization': 'Bearer ' + key}
    )
    return response['data'][0]['embedding']


def openai_responses_chat(model, prompt, max_tokens, effort):
    import openai

    client = openai.OpenAI(api_key=_require_env('OPENAI_API_KEY'))
    response = client.responses.create(
        model=model,
        input=prompt,
        max_output_tokens=max_tokens,
        reasoning={'effort': effort},
    )
    return response.output_text


def openai_embed(text):
    import openai

    client = openai.OpenAI(api_key=_require_env('OPENAI_API_KEY'))
    response = client.embeddings.create(
        model='text-embedding-3-large',
        input=text,
    )
    return response.data[0].embedding


def _gemini_generation_config(max_tokens):
    if max_tokens is None:
        return {}
    return {'maxOutputTokens': int(max_tokens)}


def _gemini_extract_text(response):
    candidates = response.get('candidates') or []
    if not candidates:
        raise RuntimeError(f'Gemini returned no candidates: {response}')

    parts = candidates[0].get('content', {}).get('parts') or []
    text = ''.join(part.get('text', '') for part in parts)
    if text:
        return text

    finish_reason = candidates[0].get('finishReason')
    prompt_feedback = response.get('promptFeedback')
    raise RuntimeError(
        'Gemini response did not include text'
        f' (finishReason={finish_reason}, promptFeedback={prompt_feedback})'
    )


def gemini_chat(model, prompt, max_tokens=8192, effort=None, system_instruction=None):
    key = _require_env('GEMINI_API_KEY')
    payload = {
        'contents': [{
            'role': 'user',
            'parts': [{'text': prompt}],
        }],
    }

    generation_config = _gemini_generation_config(max_tokens)
    if generation_config:
        payload['generationConfig'] = generation_config

    if system_instruction:
        payload['systemInstruction'] = {
            'parts': [{'text': system_instruction}],
        }

    model_path = _model_path(model)
    response = _post_json(
        f'{GEMINI_API_BASE}/{model_path}:generateContent',
        payload,
        {'x-goog-api-key': key}
    )
    return _gemini_extract_text(response)


def gemini_embed(model, text, output_dimensionality=None):
    key = _require_env('GEMINI_API_KEY')
    payload = {
        'content': {
            'parts': [{'text': text}],
        },
    }
    if output_dimensionality is not None:
        payload['embedContentConfig'] = {
            'outputDimensionality': int(output_dimensionality),
        }

    model_path = _model_path(model)
    response = _post_json(
        f'{GEMINI_API_BASE}/{model_path}:embedContent',
        payload,
        {'x-goog-api-key': key}
    )
    return response['embedding']['values']
