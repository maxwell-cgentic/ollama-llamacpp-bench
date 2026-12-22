#!/usr/bin/env bash
# One command: install Ollama and llama.cpp if missing, get gpt-oss-120b for each, and open a side-by-side chat.
# Both run with their normal default settings.
#   ./chat.sh            side-by-side chat page in your browser
#   ./chat.sh ollama     terminal chat, Ollama only
#   ./chat.sh llamacpp   terminal chat, llama.cpp only
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$HOME/.local/llm-tools"
LLAMA="$TOOLS/llama.cpp"   # our own copy, so it never picks up the llama-server that ships inside Ollama
export PATH="$TOOLS/ollama:/Applications/Ollama.app/Contents/Resources:$PATH"
HF=(--hf-repo ggml-org/gpt-oss-120b-GGUF --hf-file gpt-oss-120b-MXFP4.gguf)

install_llamacpp() {
  [ -x "$LLAMA/llama-server" ] && return
  echo "Installing llama.cpp (official macOS release)"
  url=$(curl -fsSL 'https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=10' | python3 -c "import json,sys
print(next(a['browser_download_url'] for r in json.load(sys.stdin) for a in r['assets'] if a['name'].endswith('bin-macos-arm64.tar.gz')))")
  mkdir -p "$LLAMA" && curl -fL "$url" | tar xz -C "$LLAMA" --strip-components 1
}

install_ollama() {
  command -v ollama >/dev/null || {
    echo "Installing Ollama"
    mkdir -p "$TOOLS/ollama" && curl -fL https://ollama.com/download/ollama-darwin.tgz | tar xz -C "$TOOLS/ollama"
  }
  curl -sf localhost:11434/api/tags >/dev/null || { (ollama serve >"$TOOLS/ollama.log" 2>&1 &); sleep 3; }
  ollama pull gpt-oss:120b
}

case "${1:-both}" in
  ollama)   install_ollama; exec ollama run gpt-oss:120b ;;
  llamacpp) install_llamacpp; exec "$LLAMA/llama-cli" "${HF[@]}" --jinja ;;
  both)
    install_ollama; install_llamacpp
    echo "Starting llama.cpp (downloads the model the first time; progress in $TOOLS/llama-server.log)"
    "$LLAMA/llama-server" "${HF[@]}" --jinja --port 8080 >"$TOOLS/llama-server.log" 2>&1 & LSRV=$!
    python3 "$HERE/ui/server.py" 7860 & UI=$!
    trap 'kill $LSRV $UI 2>/dev/null; exit 0' INT TERM
    sleep 1; open http://localhost:7860
    echo "Chat page: http://localhost:7860  (a dot turns green when that engine is ready; Ctrl-C to stop)"
    wait ;;
  *) echo "usage: ./chat.sh [ollama | llamacpp]" >&2; exit 1 ;;
esac
