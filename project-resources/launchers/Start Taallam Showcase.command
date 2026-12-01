#!/bin/bash
# Start the installed Ta'allam apps against the hosted demo. Leave open apps alone.
set -u
export PATH="$HOME/Library/Android/sdk/platform-tools:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin"
support="$HOME/Library/Application Support/Taallam Showcase"
mac="$HOME/Applications/Madrasa Teacher.app"
mirror="$HOME/Applications/Pixel Mirror.app"
pixel=47121FDKD0014G
iphone=00008130-000A01D82246001C
android_app=uk.synthetiq.madrasa.madrasa_platform
ios_app=uk.synthetiq.madrasa.madrasaPlatform

if ! curl -fsSL --max-time 8 https://madrasa.khubaib.me/ >/dev/null; then
  echo 'Hosted demo is unreachable. Check the Mac network and run this again.' >&2
  exit 1
fi
echo 'Hosted demo answered.'

mac_pid=$(pgrep -f '/Madrasa Teacher.app/Contents/MacOS/Madrasa Teacher$' | head -1)
if [[ -n "$mac_pid" ]]; then
  echo 'Mac: teacher app already running.'
elif open "$mac"; then
  for attempt in {1..20}; do
    mac_pid=$(pgrep -f '/Madrasa Teacher.app/Contents/MacOS/Madrasa Teacher$' | head -1)
    [[ -n "$mac_pid" ]] && break
    sleep .5
  done
  if [[ -n "$mac_pid" ]]; then
    "$support/select-teacher" "$mac_pid" || true
  fi
else
  echo 'Mac: installed teacher app could not be opened.'
fi

if [[ $(adb -s "$pixel" get-state 2>/dev/null || true) == device ]]; then
  if adb -s "$pixel" shell pidof "$android_app" >/dev/null 2>&1; then
    echo 'Pixel: Ta’allam already running.'
  else
    python3 "$support/select-parent.py" || echo 'Pixel: choose Parent in the app if prompted.'
  fi
  if pgrep -f "[s]crcpy.*--serial $pixel" >/dev/null; then
    echo 'Pixel: mirror already running.'
  else
    open "$mirror"
  fi
else
  echo 'Pixel: connect and unlock it over USB.'
fi

if xcrun devicectl list devices 2>/dev/null | awk -v id="$iphone" '$0 ~ id && /[[:space:]](available|connected)[[:space:]]/ {found=1} END{exit !found}'; then
  processes=$(xcrun devicectl device info processes --device "$iphone" 2>/dev/null || true)
  if [[ "$processes" == *'Taallam Family.app/Runner'* || "$processes" == *'Madrasa Family.app/Runner'* ]]; then
    echo 'iPhone: Ta’allam already running.'
  elif xcrun devicectl device process launch --device "$iphone" "$ios_app"; then
    python3 "$support/select-student.py" || echo 'iPhone: Ta’allam opened. Choose Student if prompted.'
  fi
else
  echo 'iPhone: unavailable. Connect and unlock it, then run this launcher again.'
fi
