#!/usr/bin/env bash
# Run a command, killing it if swap use grows by more than LIMIT_MB (protects the user's other apps).
#   streaming/run_guarded.sh LIMIT_MB command args...
LIMIT_MB=$1; shift
swap_mb() { sysctl -n vm.swapusage | sed -E 's/.*used = ([0-9.]+)M.*/\1/' | cut -d. -f1; }
BASE=$(swap_mb)
"$@" & PID=$!
PEAK=$BASE
while kill -0 $PID 2>/dev/null; do
  NOW=$(swap_mb); (( NOW > PEAK )) && PEAK=$NOW
  if (( NOW - BASE > LIMIT_MB )); then
    echo "GUARD: swap grew $((NOW - BASE)) MB (> $LIMIT_MB); stopping PID $PID" >&2
    kill $PID; sleep 2; kill -9 $PID 2>/dev/null; wait $PID 2>/dev/null; exit 99
  fi
  sleep 1
done
wait $PID; RC=$?
echo "GUARD: done rc=$RC, swap baseline ${BASE} MB, peak ${PEAK} MB"
exit $RC
