#!/usr/bin/env bash
# Start a debug reviewer against the local CLI project only.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  web) device=web-server; entry=main_demo; args=() ;;
  ios)
    device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
matches=[d["udid"] for runtime,devices in json.load(sys.stdin)["devices"].items()
         if ".iOS-" in runtime for d in devices if d["name"]=="Madrasa Family QA"]
if len(matches)!=1: sys.exit("Expected one available iPhone simulator named Madrasa Family QA")
print(matches[0])')
    xcrun simctl bootstatus "$device" -b
    simulator_app="$(xcode-select -p)/Applications/Simulator.app"
    if [[ -d "$simulator_app" ]]; then open "$simulator_app"; fi
    entry=main_family; args=() ;;
  macos) device=macos; entry=main_teacher; args=() ;;
  *) echo "Usage: scripts/ui_review.sh web|ios|macos" >&2; exit 2 ;;
esac
umask 077
review_dir=$(mktemp -d)
trap 'rm -r -- "$review_dir"' EXIT
supabase status -o json > "$review_dir/status.json"
python3 - "$review_dir" <<'PY'
import json,re,sys
from pathlib import Path
from urllib.parse import urlsplit
folder=Path(sys.argv[1])
stack=json.loads((folder/'status.json').read_text())
url=stack['API_URL']
if urlsplit(url).hostname not in ('localhost','127.0.0.1','::1'):
    sys.exit('Review requires a loopback Supabase URL')
seed=Path('supabase/seed.sql').read_text()
password=re.search(r"extensions\.crypt\('([^']+)'",seed)
if not password:
    sys.exit('Cannot find the local seed password')
settings={'SUPABASE_URL':url,'SUPABASE_ANON_KEY':stack['ANON_KEY'],'LOCAL_UI_REVIEW':'true',
          'LOCAL_REVIEW_PASSWORD':password[1]}
for role,login in [('TEACHER','amina'),('STUDENT','ahmed'),('PARENT','ahmed.parent')]:
    settings['LOCAL_REVIEW_'+role+'_EMAIL']=login+'@madrasa.test'
# Optional read-aloud trial (docs/09-open-questions.md, item 14).
import os
for name in ('FOLLOW_SERVER_URL','FOLLOW_SERVER_TOKEN'):
    if os.environ.get(name): settings[name]=os.environ[name]
(folder/'defines.json').write_text(json.dumps(settings))
PY
if [[ "$device" != web-server && "$(uname -m)" == arm64 ]]; then
  printf 'ARCHS = arm64\nONLY_ACTIVE_ARCH = YES\n' > "$review_dir/arch.xcconfig"
  export XCODE_XCCONFIG_FILE="$review_dir/arch.xcconfig"
fi
cd app
if [[ "$device" == web-server ]]; then
  port=${MADRASA_REVIEW_PORT:-5180}
  flutter build web --debug --no-web-resources-cdn --no-wasm-dry-run \
    -t "lib/$entry.dart" --dart-define-from-file="$review_dir/defines.json" \
    --output="$review_dir/site"
  echo "Open http://localhost:$port"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$review_dir/site"
  exit
fi
flutter run --debug -d "$device" -t "lib/$entry.dart" --dart-define-from-file="$review_dir/defines.json" ${args[@]+"${args[@]}"}
