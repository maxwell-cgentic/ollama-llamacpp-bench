#!/usr/bin/env bash
# Ollama, CPU only (num_gpu 0), measured by the timing fields Ollama returns from /api/generate.
source "$(dirname "$0")/../common.sh"
install_ollama; ollama_cpu_model
preflight
ollama stop gpt-oss-120b-cpu 2>/dev/null; sleep 2
BODY=$(python3 -c "import json,sys;print(json.dumps({'model':'gpt-oss-120b-cpu','prompt':sys.argv[1],'stream':False,'options':{'num_gpu':0,'num_thread':int(sys.argv[2]),'num_predict':int(sys.argv[3]),'temperature':0,'seed':0}}))" "$PROMPT" "$THREADS" "$GEN_TOKENS")
PEAK=$(mktemp); echo 0 >"$PEAK"
( while sleep 1; do r=$(ps -Ao rss=,command= | awk '/ollama runner/ && !/awk/ {s+=$1} END{print s+0}'); [ "$r" -gt "$(cat "$PEAK")" ] && echo "$r" >"$PEAK"; done ) & SAMPLER=$!
J=$(curl -s localhost:11434/api/generate -d "$BODY"); kill $SAMPLER 2>/dev/null
read PP TG < <(echo "$J" | python3 -c "import json,sys;d=json.load(sys.stdin);print(d['prompt_eval_count']/d['prompt_eval_duration']*1e9, d['eval_count']/d['eval_duration']*1e9)")
RSS=$(awk '{printf "%.2f",$1/1048576}' "$PEAK"); rm -f "$PEAK"
record ollama "$PP" "$TG" "$RSS" "num_gpu=0; prefill from the short fixed prompt"
ollama stop gpt-oss-120b-cpu 2>/dev/null
