# Shared settings for chat.sh and the bench scripts. Override any of these with env vars.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLS="${TOOLS:-$HOME/.local/llm-tools}"                       # where llama.cpp and ollama get installed
MODELS="${MODELS:-$HOME/models}"
GGUF="${GGUF:-$MODELS/gpt-oss-120b-MXFP4.gguf}"                 # llama.cpp model file
GGUF_URL="https://huggingface.co/ggml-org/gpt-oss-120b-GGUF/resolve/main/gpt-oss-120b-MXFP4.gguf"
OLLAMA_MODEL="${OLLAMA_MODEL:-gpt-oss:120b}"
THREADS="${THREADS:-$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null || sysctl -n hw.physicalcpu)}"
PROMPT_TOKENS="${PROMPT_TOKENS:-512}"   # bench prefill length
GEN_TOKENS="${GEN_TOKENS:-128}"         # bench decode length
SWAP_LIMIT_MB="${SWAP_LIMIT_MB:-4096}"  # run_guarded kills a bench if swap grows past this
PROMPT="Explain how a refrigerator moves heat from inside to outside, step by step, then give two practical tips to make one use less electricity."
RESULTS="$HERE/results/$(hostname -s).jsonl"
export PATH="$TOOLS/llama.cpp:$TOOLS/ollama:$PATH"

machine() { echo "$(sysctl -n machdep.cpu.brand_string) $(( $(sysctl -n hw.memsize) / 1073741824 ))GB"; }
swap_mb() { sysctl -n vm.swapusage | sed -E 's/.*used = ([0-9.]+)M.*/\1/'; }

install_llamacpp() {
  command -v llama-cli >/dev/null && return
  echo "Installing llama.cpp (latest macOS arm64 release) into $TOOLS/llama.cpp"
  local url; url=$(curl -fsSL 'https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=10' | python3 -c "import json,sys
print(next(a['browser_download_url'] for r in json.load(sys.stdin) for a in r['assets'] if a['name'].endswith('bin-macos-arm64.tar.gz')))")
  mkdir -p "$TOOLS/llama.cpp"; curl -fL "$url" | tar xz -C "$TOOLS/llama.cpp" --strip-components 1
}

install_ollama() {
  command -v ollama >/dev/null || {
    echo "Installing Ollama CLI into $TOOLS/ollama"
    mkdir -p "$TOOLS/ollama"; curl -fL https://ollama.com/download/ollama-darwin.tgz | tar xz -C "$TOOLS/ollama"
    [ -x "$TOOLS/ollama/ollama" ] || ln -sf "$(find "$TOOLS/ollama" -name ollama -type f -perm +111 | head -1)" "$TOOLS/ollama/ollama"
  }
  curl -sf localhost:11434/api/tags >/dev/null || { (ollama serve >"$TOOLS/ollama-serve.log" 2>&1 &); sleep 3; }
}

download_gguf() {
  [ -f "$GGUF" ] && [ ! -f "$GGUF.part" ] && return
  echo "Downloading gpt-oss-120b GGUF (~65 GB) to $GGUF (resumable: rerun if it stops)"
  mkdir -p "$(dirname "$GGUF")"; touch "$GGUF.part"
  curl -fL -C - -o "$GGUF" "$GGUF_URL" && rm -f "$GGUF.part"
}

# The CPU-only Ollama model: same weights, GPU offload forced off.
ollama_cpu_model() {
  ollama list | grep -q "^$OLLAMA_MODEL" || ollama pull "$OLLAMA_MODEL"
  printf 'FROM %s\nPARAMETER num_gpu 0\nPARAMETER num_thread %s\n' "$OLLAMA_MODEL" "$THREADS" | ollama create gpt-oss-120b-cpu -f - >/dev/null
}

ram_warning() {
  local gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
  [ "$gb" -lt 72 ] && echo "Note: this Mac has ${gb} GB RAM and the model is ~65 GB, so it will page from SSD and be slow." >&2 || true
}

# Cold start: drop the GGUF from the page cache so the bench starts from SSD.
cold() { [ -f "$GGUF" ] && python3 "$HERE/tools/evict.py" "$GGUF" --evict || true; }

# Refuse to start if another heavy process is already running (one big model at a time).
preflight() {
  local busy; busy=$(ps -Ao rss=,comm= | awk '$1 > 4000000 {print $2}' | grep -Ev 'WindowServer|kernel_task' || true)
  if [ -n "$busy" ]; then echo "Something big is already running: $busy. Stop it first." >&2; exit 1; fi
  echo "machine: $(machine) | threads $THREADS | swap guard ${SWAP_LIMIT_MB}MB | $(swap_mb)MB swap in use"
}

# record ENGINE PREFILL_TPS DECODE_TPS PEAK_RSS_GB NOTE
record() {
  mkdir -p "$HERE/results"
  printf '{"date":"%s","machine":"%s","engine":"%s","model":"gpt-oss-120b","threads":%s,"prompt_tokens":%s,"gen_tokens":%s,"prefill_tps":%s,"decode_tps":%s,"peak_rss_gb":%s,"note":"%s"}\n' \
    "$(date -u +%FT%TZ)" "$(machine)" "$1" "$THREADS" "$PROMPT_TOKENS" "$GEN_TOKENS" "${2:-null}" "${3:-null}" "${4:-null}" "$5" | tee -a "$RESULTS"
}
