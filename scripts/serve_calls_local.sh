#!/bin/sh
# Run the local call server and edge functions together. For simulator/Mac only.
set -eu
cd "$(dirname "$0")/.."
umask 077
secrets_dir=$(mktemp -d)
trap 'test -z "${media_pid:-}" || kill "$media_pid" 2>/dev/null || true; rm -rf "$secrets_dir"' EXIT
call_secret=$(openssl rand -hex 32)
printf 'LIVEKIT_API_KEY=madrasa-local\nLIVEKIT_API_SECRET=%s\nLIVEKIT_URL=ws://127.0.0.1:7880\n' "$call_secret" > "$secrets_dir/functions.env"
printf 'port: 7880\nbind_addresses: ["127.0.0.1"]\nrtc:\n  node_ip: 127.0.0.1\n  udp_port: 7882\n  tcp_port: 7881\nkeys:\n  madrasa-local: %s\n' "$call_secret" > "$secrets_dir/livekit.yml"
livekit-server --config "$secrets_dir/livekit.yml" > "$secrets_dir/calls.log" 2>&1 &
media_pid=$!
supabase functions serve --env-file "$secrets_dir/functions.env"
