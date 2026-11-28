#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
umask 077
status=$(supabase status -o env)
url=$(echo "$status" | sed -n 's/^API_URL="\([^"]*\)"$/\1/p')
key=$(echo "$status" | sed -n 's/^ANON_KEY="\([^"]*\)"$/\1/p')
test -n "$url" && test -n "$key" || { echo 'Local Supabase settings unavailable' >&2; exit 1; }
printf 'SUPABASE_URL=%s\nSUPABASE_ANON_KEY=%s\n' "$url" "$key" > app/.env
