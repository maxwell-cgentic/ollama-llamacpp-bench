#!/usr/bin/env bash
# Benchmark both engines one after the other (never at the same time), then print the scoreboard.
cd "$(dirname "$0")"
for e in ${@:-llamacpp ollama}; do
  echo "=== $e ==="; ./engines/$e.sh || echo "($e failed)"; sleep 20   # let RAM settle
done
python3 scoreboard.py
