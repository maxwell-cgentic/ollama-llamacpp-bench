#!/usr/bin/env bash
# Stock llama.cpp, CPU only (-ngl 0), default mmap, measured by llama.cpp's own llama-bench.
source "$(dirname "$0")/../common.sh"
install_llamacpp; download_gguf
preflight; cold
OUT=$(mktemp)
/usr/bin/time -l "$HERE/tools/run_guarded.sh" "$SWAP_LIMIT_MB" \
  llama-bench -m "$GGUF" -ngl 0 -t "$THREADS" -p "$PROMPT_TOKENS" -n "$GEN_TOKENS" -r 1 -o json >"$OUT" 2>"$OUT.err"
RC=$?
PP=$(python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print(next((r['avg_ts'] for r in d if r['n_prompt']>0),'null'))" "$OUT" 2>/dev/null)
TG=$(python3 -c "import json,sys;d=json.load(open(sys.argv[1]));print(next((r['avg_ts'] for r in d if r['n_gen']>0),'null'))" "$OUT" 2>/dev/null)
RSS=$(awk '/maximum resident set size/ {printf "%.2f", $1/1073741824}' "$OUT.err")
record llama.cpp "$PP" "$TG" "$RSS" "llama-bench -ngl 0 mmap cold rc=$RC"
