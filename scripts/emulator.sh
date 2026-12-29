# Starts a phone that a Linux computer pretends to be, for try-in-emulator.sh and try-friends-in-emulator.sh, which `source` this
# with the Android they want, as a number. Stops it, and prints its pictures, when they end.
level="${1:-36}"
work=build/emulator
rm -rf "$work"
mkdir -p "$work"
tools="$ANDROID_HOME/cmdline-tools/latest/bin"
image="system-images;android-$level;google_apis;x86_64"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$PWD/$work/avd"
mkdir -p "$ANDROID_AVD_HOME"
(yes || true) | "$tools/sdkmanager" --licenses > /dev/null 2>&1 || true
"$tools/sdkmanager" "emulator" "platform-tools" "$image" > "$work/sdk.log" 2>&1 || { tail -20 "$work/sdk.log"; exit 1; }
echo no | "$tools/avdmanager" create avd --force --name teacup --package "$image" --device pixel_6 > "$work/avd.log" 2>&1 || { cat "$work/avd.log"; exit 1; }
# Fewer dots than a real phone, because the processor draws each of them.
printf 'hw.ramSize=6144\nhw.cpu.ncore=4\nhw.keyboard=no\nhw.lcd.width=360\nhw.lcd.height=800\nhw.lcd.density=160\n' >> "$ANDROID_AVD_HOME/teacup.avd/config.ini"

emulator -avd teacup -no-window -no-audio -no-boot-anim -no-snapshot -no-metrics -gpu swiftshader_indirect -accel on > "$work/emulator.log" 2>&1 &
phone=$!
# The pictures, small, as words in the log: a cloud session can read that and can't fetch what a run keeps.
pictures() {
  python3 - "$work" <<'PY' || true
import base64, io, sys
from pathlib import Path
from PIL import Image
for path in sorted(Path(sys.argv[1]).glob("*.png")):
    small = Image.open(path).convert("RGB")
    small.thumbnail((400, 640))
    out = io.BytesIO()
    small.save(out, "JPEG", quality=70)
    print(f"PICTURE {path.stem} {base64.b64encode(out.getvalue()).decode()}")
PY
}
tidy() { pictures; adb emu kill > /dev/null 2>&1 || true; for _ in $(seq 20); do kill $phone 2> /dev/null || break; sleep 1; done; kill -9 $phone 2> /dev/null || true; rm -rf "$ANDROID_AVD_HOME" || true; }
trap tidy EXIT
booted=no
for _ in $(seq 150); do
  if [ "$(timeout 10 adb shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = 1 ]; then booted=yes; break; fi
  kill -0 $phone 2> /dev/null || break
  sleep 2
done
[ $booted = yes ] || { tail -40 "$work/emulator.log"; echo "::error::The pretend phone did not start"; exit 1; }
adb shell settings put secure immersive_mode_confirmations confirmed  # The phone's own words about how to leave a full screen.
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.hole || true  # A hole for the camera, to keep clear of.

# Puts an app in, and says its ID.
put_in() {
  timeout 600 adb install -r "$1" > "$work/install.log" 2>&1 || { cat "$work/install.log" >&2; exit 1; }
  adb shell pm list packages com.teacuptide | tr -d '\r' | sed -n 's/^package://p' | head -1
}
