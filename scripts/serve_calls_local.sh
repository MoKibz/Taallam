#!/bin/sh
# Start the Mac/simulator call service, edge functions and durable room cleanup.
set -eu
cd "$(dirname "$0")/.."
umask 077
secrets_dir=$(mktemp -d)
cleanup() {
    for pid in "${sweep_pid:-}" "${media_pid:-}"; do
        test -z "$pid" || kill "$pid" 2>/dev/null || true
    done
    rm -rf "$secrets_dir"
}
trap cleanup EXIT
call_secret=$(openssl rand -hex 32)
sweep_key=$(openssl rand -hex 32)
supabase status -o json > "$secrets_dir/status.json"
anon_key=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["ANON_KEY"])' "$secrets_dir/status.json")
api_url=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["API_URL"])' "$secrets_dir/status.json")
printf 'LIVEKIT_API_KEY=madrasa-local\nLIVEKIT_API_SECRET=%s\nLIVEKIT_URL=ws://127.0.0.1:7880\nLIVEKIT_ADMIN_URL=http://host.docker.internal:7880\nROOM_SWEEP_KEY=%s\n' "$call_secret" "$sweep_key" > "$secrets_dir/functions.env"
printf 'port: 7880\nbind_addresses: ["127.0.0.1"]\nroom:\n  auto_create: false\nrtc:\n  node_ip: 127.0.0.1\n  enable_loopback_candidate: true\n  udp_port: 7882\n  tcp_port: 7881\nkeys:\n  madrasa-local: %s\n' "$call_secret" > "$secrets_dir/livekit.yml"
printf 'header = "Authorization: Bearer %s"\nheader = "apikey: %s"\nheader = "X-Room-Sweep-Key: %s"\n' "$anon_key" "$anon_key" "$sweep_key" > "$secrets_dir/sweep.curl"
livekit-server --config "$secrets_dir/livekit.yml" > "$secrets_dir/calls.log" 2>&1 &
media_pid=$!
(
    while :; do
        curl -fsS -o /dev/null --max-time 10 --config "$secrets_dir/sweep.curl" -X POST "$api_url/functions/v1/room-sweep" 2>/dev/null || true
        sleep 2
    done
) &
sweep_pid=$!
supabase functions serve --env-file "$secrets_dir/functions.env"
