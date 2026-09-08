;Import Python helpers for OpenRouter, OpenAI, and Gemini
!(import! &self (library lib_llm.py))

;Create string by appending the list entries
(= (py-str-helper () $outp) $outp)
(= (py-str-helper $L $outp)
   (let* (($head (car-atom $L))
          ($tail (cdr-atom $L))
          ($outp2 (py-call (operator.add $outp (py-call (str $head))))))
     (py-str-helper $tail $outp2)))
(= (py-str $L) (py-str-helper $L ""))

;Evaluate expression via py-call:
(= (py-eval $str)
   (let $dict (py-call (dict))
        (py-call (quote (eval $str $dict $dict)))))

;Function to prompt GPT via OpenAI API:
(= (useGPT $prompt)
   (useGPT gpt-5.2 1000000 medium $prompt))
(= (useGPT $model $max_tokens $effort $prompt)
   (py-call (lib_llm.openai_responses_chat $model $prompt $max_tokens $effort)))

;Function to prompt a model via OpenRouter API:
(= (useOpenRouter $model $prompt)
   (useOpenRouter $model 100000 medium $prompt))
(= (useOpenRouter $model $max_tokens $effort $prompt)
   (py-call (lib_llm.openrouter_chat $model $prompt $max_tokens $effort)))

;Function to prompt a Gemini model via Gemini API:
(= (useGemini $prompt)
   (useGemini gemini-2.5-flash 8192 medium $prompt))
(= (useGemini $model $prompt)
   (useGemini $model 8192 medium $prompt))
(= (useGemini $model $max_tokens $effort $prompt)
   (py-call (lib_llm.gemini_chat $model $prompt $max_tokens $effort)))

(= (sread-safe $w)
   (case (catch (sread $w))
         (((Error $A $B) (empty))
          ($z $z))))

(= (useGPTEmbedding $text)
   (py-call (lib_llm.openai_embed $text)))

(= (useOpenRouterEmbedding $model $text)
   (py-call (lib_llm.openrouter_embed $model $text)))

(= (useGeminiEmbedding $text)
   (useGeminiEmbedding gemini-embedding-001 $text))
(= (useGeminiEmbedding $model $text)
   (py-call (lib_llm.gemini_embed $model $text)))
