# ollama-llamacpp-bench

This repo runs **gpt-oss-120b on a Mac mini, CPU only (no GPU / Metal)** in **Ollama** and **llama.cpp**. You can chat with it in either engine and benchmark them side by side.

## Chat: one terminal command

Each command clones this repo, installs the engine if it's missing, downloads gpt-oss-120b if it's missing, and opens a chat in the terminal.

**Ollama**
```bash
git clone https://github.com/maxwell-cgentic/ollama-llamacpp-bench.git ~/ollama-llamacpp-bench 2>/dev/null; ~/ollama-llamacpp-bench/chat.sh ollama
```

**llama.cpp**
```bash
git clone https://github.com/maxwell-cgentic/ollama-llamacpp-bench.git ~/ollama-llamacpp-bench 2>/dev/null; ~/ollama-llamacpp-bench/chat.sh llamacpp
```

The first run downloads about 65 GB per engine. Later runs go straight into the chat. Type `/bye` (Ollama) or press Ctrl-C (llama.cpp) to quit.

What gets installed and where (no Homebrew or sudo needed):

| | engine | model |
|---|---|---|
| Ollama | the `ollama` CLI goes in `~/.local/llm-tools/ollama`, and `ollama serve` starts in the background | `ollama pull gpt-oss:120b`, wrapped as `gpt-oss-120b-cpu` with `num_gpu 0` |
| llama.cpp | the latest official macOS arm64 release goes in `~/.local/llm-tools/llama.cpp` | `ggml-org/gpt-oss-120b-GGUF` (MXFP4) goes to `~/models/gpt-oss-120b-MXFP4.gguf`; the download resumes if you rerun it |

The chat runs `llama-cli -ngl 0` (llama.cpp) or `ollama run gpt-oss-120b-cpu` (Ollama).

## Benchmark

```bash
cd ~/ollama-llamacpp-bench
./run_all.sh              # both engines, one after the other
./run_all.sh ollama       # only one
python3 scoreboard.py     # rebuild RESULTS.md
```

- **llama.cpp** is measured with its own `llama-bench` (`-ngl 0`, mmap). The model is evicted from the page cache first, so it starts cold from SSD.
- **Ollama** is measured with the timing fields from its own `/api/generate` (`num_gpu 0`).
- Both use the same thread count (the performance cores) and greedy sampling. Results go to `results/<hostname>.jsonl`.
- Safety: a bench refuses to start if another process is using more than 4 GB, and `tools/run_guarded.sh` stops it if swap grows by more than 4 GB.

Settings are env vars (see `common.sh`): `THREADS`, `PROMPT_TOKENS` (512), `GEN_TOKENS` (128), `SWAP_LIMIT_MB`, `GGUF`, `OLLAMA_MODEL`.

> The model is about 65 GB. A Mac mini with less than about 72 GB of RAM will page from SSD and run slowly in both engines.
