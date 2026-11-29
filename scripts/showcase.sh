#!/usr/bin/env bash
# Launch the fictional, loopback-only demo. Leave this terminal running.
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-mac}" in
  mac) pixel=false ;;
  pixel) pixel=true ;;
  *) echo 'Usage: scripts/showcase.sh [mac|pixel]' >&2; exit 2 ;;
esac

port=${MADRASA_REVIEW_PORT:-5195}
url="http://127.0.0.1:$port/"
if curl -fs --max-time 1 "$url" >/dev/null; then
  echo "Port $port is already in use. Choose another with MADRASA_REVIEW_PORT." >&2
  exit 1
fi
if $pixel; then
  command -v adb >/dev/null
  if [[ $(adb get-state 2>/dev/null) != device ]]; then
    echo 'Connect and unlock the Pixel over USB first.' >&2
    exit 1
  fi
  api_port=$(supabase status -o json | python3 -c '
import json,sys
from urllib.parse import urlsplit
url=urlsplit(json.load(sys.stdin)["API_URL"])
if url.hostname not in ("127.0.0.1","localhost"): sys.exit("Expected local Supabase")
print(url.port)
')
fi

MADRASA_REVIEW_PORT="$port" scripts/ui_review.sh web &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

until curl -fs --max-time 1 "${url}flutter_bootstrap.js" >/dev/null; do
  if ! kill -0 "$server" 2>/dev/null; then
    wait "$server"
    exit 1
  fi
  sleep 1
done
echo "Choose Teacher, Student or Parent at $url"

if $pixel; then
  adb reverse "tcp:$port" "tcp:$port"
  adb reverse "tcp:$api_port" "tcp:$api_port"
  adb shell am start -a android.intent.action.VIEW -d "$url"
fi
if [[ $(uname -s) == Darwin ]]; then open "$url"; fi
wait "$server"
