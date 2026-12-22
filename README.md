# ollama-llamacpp-bench

Chat with **gpt-oss-120b** in **Ollama** and **llama.cpp** side by side, each with its normal default settings.

## One command

```bash
git clone https://github.com/maxwell-cgentic/ollama-llamacpp-bench.git ~/ollama-llamacpp-bench 2>/dev/null; ~/ollama-llamacpp-bench/chat.sh
```

This command:
1. installs Ollama and llama.cpp if they're missing (official releases, no Homebrew or sudo);
2. gets gpt-oss-120b for each: `ollama pull gpt-oss:120b`, and `ggml-org/gpt-oss-120b-GGUF` for llama.cpp;
3. opens a chat page at http://localhost:7860 with Ollama on the left and llama.cpp on the right.

Type once and both models answer. Each side shows time to first token and tokens per second. "One at a time" (the default) lets each model answer in turn, so they don't slow each other down. Press Ctrl-C in the terminal to stop.

The first run downloads about 65 GB for each engine.

## Just one, in the terminal

```bash
~/ollama-llamacpp-bench/chat.sh ollama      # same as: ollama run gpt-oss:120b
~/ollama-llamacpp-bench/chat.sh llamacpp    # same as: llama-cli -hf ggml-org/gpt-oss-120b-GGUF --jinja
```
