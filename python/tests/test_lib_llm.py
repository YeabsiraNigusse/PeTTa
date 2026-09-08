import importlib.util
import io
import json

import pytest


def load_lib_llm(repo_root):
    spec = importlib.util.spec_from_file_location(
        "lib_llm_under_test",
        repo_root / "lib" / "lib_llm.py",
    )
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class FakeResponse:
    def __init__(self, payload):
        self.payload = payload

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, tb):
        return False

    def read(self):
        return json.dumps(self.payload).encode("utf-8")


def test_gemini_chat_posts_generate_content_request(monkeypatch, repo_root):
    lib_llm = load_lib_llm(repo_root)
    captured = {}

    def fake_urlopen(request):
        captured["url"] = request.full_url
        captured["headers"] = {
            key.lower(): value for key, value in request.header_items()
        }
        captured["payload"] = json.loads(request.data.decode("utf-8"))
        return FakeResponse({
            "candidates": [{
                "content": {
                    "parts": [{"text": "hello"}, {"text": " world"}]
                }
            }]
        })

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    monkeypatch.setattr(lib_llm.urllib.request, "urlopen", fake_urlopen)

    result = lib_llm.gemini_chat(
        "gemini-2.5-flash",
        "Say hello",
        max_tokens=123,
        system_instruction="Reply briefly",
    )

    assert result == "hello world"
    assert captured["url"].endswith(
        "/v1beta/models/gemini-2.5-flash:generateContent"
    )
    assert captured["headers"]["x-goog-api-key"] == "test-key"
    assert captured["payload"] == {
        "contents": [{
            "role": "user",
            "parts": [{"text": "Say hello"}],
        }],
        "generationConfig": {"maxOutputTokens": 123},
        "systemInstruction": {
            "parts": [{"text": "Reply briefly"}],
        },
    }


def test_gemini_embed_posts_embed_content_request(monkeypatch, repo_root):
    lib_llm = load_lib_llm(repo_root)
    captured = {}

    def fake_urlopen(request):
        captured["url"] = request.full_url
        captured["headers"] = {
            key.lower(): value for key, value in request.header_items()
        }
        captured["payload"] = json.loads(request.data.decode("utf-8"))
        return FakeResponse({
            "embedding": {
                "values": [0.1, 0.2, 0.3],
            },
        })

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    monkeypatch.setattr(lib_llm.urllib.request, "urlopen", fake_urlopen)

    result = lib_llm.gemini_embed(
        "models/gemini-embedding-001",
        "memory text",
        output_dimensionality=768,
    )

    assert result == [0.1, 0.2, 0.3]
    assert captured["url"].endswith(
        "/v1beta/models/gemini-embedding-001:embedContent"
    )
    assert captured["headers"]["x-goog-api-key"] == "test-key"
    assert captured["payload"] == {
        "content": {
            "parts": [{"text": "memory text"}],
        },
        "embedContentConfig": {
            "outputDimensionality": 768,
        },
    }


def test_gemini_requires_api_key(monkeypatch, repo_root):
    lib_llm = load_lib_llm(repo_root)
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)

    with pytest.raises(RuntimeError, match="GEMINI_API_KEY"):
        lib_llm.gemini_chat("gemini-2.5-flash", "hello")


def test_gemini_http_error_includes_response_body(monkeypatch, repo_root):
    lib_llm = load_lib_llm(repo_root)

    def fake_urlopen(request):
        raise lib_llm.urllib.error.HTTPError(
            request.full_url,
            404,
            "Not Found",
            {},
            io.BytesIO(b'{"error":{"message":"models/nope was not found"}}'),
        )

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    monkeypatch.setattr(lib_llm.urllib.request, "urlopen", fake_urlopen)

    with pytest.raises(RuntimeError) as excinfo:
        lib_llm.gemini_chat("nope", "hello")

    message = str(excinfo.value)
    assert "/v1beta/models/nope:generateContent" in message
    assert "models/nope was not found" in message
    assert "test-key" not in message
