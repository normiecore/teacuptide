#!/bin/bash
# A visit between three players, then the radio between two, played by itself inside the finished Android app: on Android's own
# network, by way of our real server for friends, with the phone's own locks. The server forgets those players afterwards.
#   scripts/try-friends-in-emulator.sh build/android/teacup-tide.apk [Android, as a number: 36]
# The app has to be made with TRIAL=1 PLAYS=1 ANDROID_CPU=x86_64. Needs what scripts/try-in-emulator.sh needs.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/emulator.sh "${2:-}"
id="$(put_in "$1")"
adb logcat -G 16M || true
for what in "Our visit test" "Our radio test"; do
  adb logcat -c || true
  adb logcat -v time > "$work/log.txt" 2>&1 &
  listening=$!
  begun=$SECONDS
  adb shell monkey -p "$id" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
  for _ in $(seq 180); do
    if grep -qE "$what (passed|failed)|Fatal signal|FATAL EXCEPTION" "$work/log.txt"; then break; fi
    sleep 5
  done
  sleep 3
  kill $listening 2> /dev/null || true
  cp "$work/log.txt" "$work/${what// /-}.txt"
  grep -E "godot +\(" "$work/log.txt" | grep -E "On this phone|ok  |now:|not so:|FAILED|ERROR|forgets|test (passed|failed)" | sed -E 's/^.*godot +\( *[0-9]+\): //' | grep -vE 'SceneShaderGLES3|Method/function' | cut -c1-300 | tail -150 || true
  if ! grep -q "$what passed" "$work/log.txt"; then
    grep -E "godot|AndroidRuntime" "$work/log.txt" | grep -vE "DEBUG|gles3|GL_MAX" | tail -60 | cut -c1-300 || true
    grep -m30 -E "DEBUG +\(" "$work/log.txt" | cut -c1-200 || true
    echo "::error::$what did not pass in the app"
    exit 1
  fi
  if ! grep -q "On this phone: .*https://.*locks true" "$work/log.txt"; then echo "::error::It wasn't by way of the real server, with the phone's own locks"; exit 1; fi
  echo "ok      $what, in $((SECONDS - begun)) s"
  adb shell am force-stop "$id"
  sleep 3
done
