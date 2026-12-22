#!/usr/bin/env bash
# Install the engine if missing, download gpt-oss-120b if missing, then open an interactive chat. CPU only.
#   ./chat.sh ollama
#   ./chat.sh llamacpp
source "$(dirname "$0")/common.sh"
case "$1" in
  ollama)   install_ollama; ollama_cpu_model; ram_warning; exec ollama run gpt-oss-120b-cpu ;;
  llamacpp) install_llamacpp; download_gguf; ram_warning; exec llama-cli -m "$GGUF" -ngl 0 -t "$THREADS" -c 8192 --jinja ;;
  *) echo "usage: ./chat.sh ollama | llamacpp" >&2; exit 1 ;;
esac
