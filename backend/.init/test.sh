#!/usr/bin/env bash
set -euo pipefail
WORKSPACE="/home/kavia/workspace/code-generation/two-player-tic-tac-toe-30287-30304/backend"
mkdir -p "$WORKSPACE" && cd "$WORKSPACE"
export PORT=3001
export NODE_ENV=development
OUT=$(mktemp /tmp/backend.stdout.XXXXXX)
ERR=$(mktemp /tmp/backend.stderr.XXXXXX)
# start in new session and background
setsid node index.js >"$OUT" 2>"$ERR" &
PID=$!
# determine PGID for process-group termination; tolerate if ps fails
PGID=$(ps -o pgid= "${PID}" 2>/dev/null | tr -d ' ' || true)
terminate_group(){
  local pgid="$1"
  if [ -n "$pgid" ]; then
    kill -TERM -- -"${pgid}" >/dev/null 2>&1 || true
    sleep 1
    # if processes remain, escalate
    if kill -0 -"${pgid}" >/dev/null 2>&1; then
      kill -KILL -- -"${pgid}" >/dev/null 2>&1 || true
    fi
  fi
}
cleanup(){ if [ -n "${PGID:-}" ]; then terminate_group "$PGID"; fi; wait ${PID} 2>/dev/null || true }
trap cleanup EXIT
attempts=0
max=$((20*4))
while [ $attempts -lt $max ]; do
  if curl -sSf "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; then break; fi
  attempts=$((attempts+1))
  sleep 0.25
done
if [ "$attempts" -ge $max ]; then
  echo "server failed to start; last stdout:" >&2; tail -n +1 "$OUT" >&2 || true
  echo "last stderr:" >&2; tail -n +1 "$ERR" >&2 || true
  exit 5
fi
curl -sS "http://127.0.0.1:${PORT}/health" || { echo 'health check failed' >&2; exit 3; }
curl -sS "http://127.0.0.1:${PORT}/" >/dev/null || { echo 'static serve failed' >&2; exit 4; }
