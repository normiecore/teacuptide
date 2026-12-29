#!/bin/bash
# Runs the finished iPhone app in a simulator. Fails if the game's files can't be read while a home is saved, if the game
# doesn't find its link to Apple or can't read what it answers, or if the link in an invitation doesn't reach it. macOS on Apple silicon only.
#   scripts/try-in-simulator.sh path/to/Shellbound.app
# Godot's own simulator library is Intel only, so this takes the real iPhone program and relabels a copy for the simulator.
set -euo pipefail
cd "$(dirname "$0")/.."
work=build/simulator
simctl() { perl -e 'alarm shift; exec @ARGV' "${LIMIT:-240}" xcrun simctl "$@"; }  # The simulator sometimes never answers.
rm -rf "$work"
mkdir -p "$work"
app="$work/Shellbound.app"
cp -R "$1" "$app"
xcrun vtool -arch arm64 -set-build-version iossim 15.0 "$(xcrun --sdk iphonesimulator --show-sdk-version)" -replace -output "$work/program" "$app/Shellbound"
mv "$work/program" "$app/Shellbound"
chmod +x "$app/Shellbound"
plutil -replace CFBundleSupportedPlatforms -json '["iPhoneSimulator"]' "$app/Info.plist"
plutil -replace DTPlatformName -string iphonesimulator "$app/Info.plist"
id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"
rm -rf "$app/_CodeSignature" "$app/embedded.mobileprovision"
phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for r, ds in json.load(sys.stdin)["devices"].items() if "iOS" in r for d in ds if d["name"].startswith("iPhone")]
print(found[-1])')"
simctl boot "$phone" || true
LIMIT=600 simctl bootstatus "$phone" -b > "$work/boot.log"
trap 'simctl shutdown "$phone" || true' EXIT

# Files are read while folders are looked at beside it, as they are during a save. Once as testers get it, where none may go
# missing, and once without the whole path to the game data, to see that this would still notice.
mv "$app/Shellbound.pck" "$work/kept.pck"
python3 scripts/pack_reading_test.py "$app/Shellbound.pck"
plutil -insert godot_cmdline -json '["--headless"]' "$app/Info.plist"
reading() {
  date "+%T trying $1" >&2
  codesign --force --sign - --timestamp=none "$app"
  simctl install "$phone" "$app"
  xcrun simctl spawn "$phone" log stream --level debug --style compact --predicate 'process == "Shellbound" AND subsystem == "'"$id"'"' > "$work/$1.log" 2>&1 &
  local listening=$!
  sleep 3
  xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" > "$work/$1.out" 2>&1 &
  local playing=$!
  for _ in $(seq 30); do
    sleep 2
    if grep -aqE "Read while saving: [0-9]+ files" "$work/$1.log" "$work/$1.out"; then break; fi
  done
  LIMIT=30 simctl terminate "$phone" "$id" > /dev/null 2>&1 || true
  kill $listening $playing 2> /dev/null || true
  cat "$work/$1.log" "$work/$1.out" | grep -aoE "Read while saving: [0-9]+ files, [0-9]+ missing" | sed -n 1p || true
}
whole="$(reading whole)"
echo "as testers get it: $whole"
plutil -remove godot_path "$app/Info.plist"
echo "without the whole path: $(reading short)"
plutil -insert godot_path -string . "$app/Info.plist"
mv "$work/kept.pck" "$app/Shellbound.pck"
if ! echo "$whole" | grep -qE ": [1-9][0-9]* files, 0 missing"; then
  tail -30 "$work/whole.log" "$work/whole.out"
  echo "::error::Files could not be read while a folder was looked at, as when a home is saved"
  exit 1
fi

# Godot's words go to the phone's log, not to the terminal. The simulator lacks Metal features the game draws with, so it is
# started without drawing, or with OpenGL if that fails.
for way in "--headless" "--rendering-method gl_compatibility --rendering-driver opengl3"; do
  log="$work/$(echo "$way" | tr -dc a-z0-9).log"
  plutil -remove godot_cmdline "$app/Info.plist" 2> /dev/null || true
  plutil -insert godot_cmdline -json "$(echo "--verbose $way" | python3 -c 'import json, sys; print(json.dumps(sys.stdin.read().split()))')" "$app/Info.plist"
  codesign --force --sign - --timestamp=none "$app"
  simctl install "$phone" "$app"
  xcrun simctl spawn "$phone" log stream --level debug --style compact --predicate 'process == "Shellbound" AND subsystem == "'"$id"'"' > "$log" 2>&1 &
  listening=$!
  sleep 3
  xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" > "$log.out" 2>&1 &
  playing=$!
  for _ in $(seq 40); do
    sleep 2
    if grep -aqE "Link to Apple: (yes|no)" "$log" || ! kill -0 $playing 2> /dev/null; then break; fi
  done
  sleep 2
  LIMIT=60 simctl io "$phone" screenshot --display=1 "$work/screen.png" 2> /dev/null || true
  running=no
  if grep -aq "Link to Apple: yes" "$log"; then
    echo "ok      the game found its link to Apple ($way)"
    # The way into a home that friends may visit. Without it "Let friends visit" can't work.
    if ! grep -aq "Lock from Apple: yes" "$log"; then
      grep -a "Lock from Apple" "$log" | cut -c1-300 || true
      echo "::error::The iPhone did not make a lock that the game understands"
      exit 1
    fi
    echo "ok      the game understands the lock the iPhone made"
    # Apple tells a phone's code only to the app's own delegate, which is Godot's. Without it our server can't reach a phone.
    if ! grep -aq "Code from Apple: yes" "$log"; then
      echo "::error::The game doesn't hear the code that Apple gives a phone for notifications"
      exit 1
    fi
    echo "ok      the game hears the code Apple gives for notifications"
    if grep -q '^friends_server="http' game/project.godot && ! grep -aq "Our server for friends: yes" "$log"; then
      echo "::error::The finished app does not use our server for friends"
      exit 1
    fi
    # An invitation's link, while the game runs and when it has to start for it. iOS asks first, so the yes is given here.
    xcrun simctl spawn "$phone" defaults write com.apple.launchservices.schemeapproval "com.apple.CoreSimulator.CoreSimulatorBridge-->teacuptide" -string "$id" || true
    # Now and then the simulator itself stops answering here: no program in it writes to the log any more and it refuses the
    # next link. So a try that fails says what state everything is in, and the next one gets a simulator started afresh.
    # A fault in the game fails all three.
    links() { grep -ac "Opened by a link" "$log" || true; }
    how_it_stands() {
      echo "the Mac: load $(sysctl -n vm.loadavg), $(memory_pressure 2> /dev/null | tail -1)"
      echo "the simulator: $(LIMIT=20 simctl list devices booted 2>&1 | grep -a "$phone" || echo "not running")"
      echo "the game: $(ps -axo pid,stat,etime,time,command | grep "[S]hellbound.app/Shellbound" | cut -c1-60 || echo "not running")"
      echo "crashes: $(find ~/Library/Logs/DiagnosticReports "$HOME/Library/Developer/CoreSimulator/Devices/$phone/data/Library/Logs" -name "*.ips" -mmin -15 2> /dev/null | xargs -n1 basename 2> /dev/null | tr '\n' ' ')"
      echo "its last words:"
      tail -3 "$log" | cut -c1-200
      LIMIT=60 simctl io "$phone" screenshot --display=1 "$work/link-$1.png" > /dev/null 2>&1 || echo "no picture"
      return 0
    }
    afresh() {
      kill $listening 2> /dev/null || true
      LIMIT=60 simctl shutdown "$phone" || true
      LIMIT=60 simctl boot "$phone" || true
      LIMIT=300 simctl bootstatus "$phone" -b > "$work/boot-again.log" || true
      xcrun simctl spawn "$phone" log stream --level debug --style compact --predicate 'process == "Shellbound" AND subsystem == "'"$id"'"' >> "$log" 2>&1 &
      listening=$!
      sleep 3
    }
    opened() {  # $1 is "running", or "starting" to close the game first.
      local try had begun
      for try in 1 2 3; do
        if [ "$1" = starting ]; then
          if [ $try = 1 ]; then LIMIT=30 simctl terminate "$phone" "$id" 2> /dev/null || true; else afresh; fi
          sleep 2
        fi
        had="$(links)"
        begun=$SECONDS
        LIMIT=60 simctl openurl "$phone" teacuptide://visit/TEST || true
        for _ in $(seq 30); do
          if [ "$(links)" -gt "$had" ]; then
            echo "$1: the link arrived after $((SECONDS - begun)) s, try $try"
            return 0
          fi
          sleep 2
        done
        echo "$1: no link after $((SECONDS - begun)) s, try $try"
        how_it_stands "$1-$try"
      done
      return 1
    }
    if opened running; then running=yes; fi
    starting=no
    if opened starting; then starting=yes; fi
  fi
  LIMIT=30 simctl terminate "$phone" "$id" 2> /dev/null || true
  kill $listening $playing 2> /dev/null || true
  if grep -aq "Link to Apple: yes" "$log"; then
    echo "a link reaches the game while it runs: $running, and when it starts it: $starting"
    if [ "$running $starting" = "yes yes" ]; then exit 0; fi
    grep -aiE "url|scene|link" "$log" | cut -c1-300 | tail -40
    echo "::error::The link in an invitation did not reach the game"
    exit 1
  fi
  echo "== $way"
  tail -30 "$log.out"
  echo "$(wc -l < "$log") lines"
  { grep -avE "\] [0-9]+: |SHA256|Loading resource|Completed load" "$log" || true; } | cut -c50-700 > "$log.short"
  sed -n 1,90p "$log.short"
  echo ...
  tail -15 "$log.short"
  if grep -aq "Link to Apple: no" "$log"; then
    echo "== what Godot says about it"
    grep -aE "GDExtension|to Apple|extension" "$log" | cut -c1-900 | sed -n 1,30p
    break
  fi
done
echo "::error::The game did not find its link to Apple"
exit 1
