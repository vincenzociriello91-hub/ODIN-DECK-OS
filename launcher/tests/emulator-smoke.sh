#!/usr/bin/env bash
# Run only on an ephemeral GitHub-hosted CI runner.
set -euo pipefail

apk=${1:?Pass the launcher debug APK}
test -s "$apk"
test "${GITHUB_ACTIONS:-}" = true
test -c /dev/kvm
sudo setfacl -m "u:$(id -un):rw" /dev/kvm

sdk="${ANDROID_HOME:?Android SDK is required}"
tools="$sdk/cmdline-tools/latest/bin"
adb=("$sdk/platform-tools/adb" -s emulator-5554)
image='system-images;android-35;google_apis;x86_64'
work=$(mktemp -d)
export ANDROID_AVD_HOME="$work/avd"
mkdir -p "$ANDROID_AVD_HOME"

cleanup() {
    if [[ -n ${emulator_pid:-} ]]; then
        kill "$emulator_pid" 2>/dev/null || true
        wait "$emulator_pid" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT

"$tools/sdkmanager" --install "$image"
printf 'no\n' | "$tools/avdmanager" create avd --name odin-smoke --package "$image"
"$sdk/emulator/emulator" -avd odin-smoke -port 5554 -accel on \
    -no-window -no-audio -no-snapshot -no-boot-anim -gpu swiftshader_indirect \
    > "$work/emulator.log" 2>&1 &
emulator_pid=$!

timeout 180 "${adb[@]}" wait-for-device || { tail -n 40 "$work/emulator.log"; exit 1; }
for ((attempt = 0; attempt < 90; attempt++)); do
    if [[ $("${adb[@]}" shell getprop sys.boot_completed | tr -d '\r') == 1 ]]; then
        break
    fi
    sleep 2
done
if [[ $("${adb[@]}" shell getprop sys.boot_completed | tr -d '\r') != 1 ]]; then
    tail -n 40 "$work/emulator.log"
    exit 1
fi
test "$("${adb[@]}" shell getprop ro.kernel.qemu | tr -d '\r')" = 1

"${adb[@]}" shell wm dismiss-keyguard
"${adb[@]}" install "$apk"
"${adb[@]}" shell am start -W -n dev.odindeck.launcher/.LauncherActivity

assert_screen() {
    local expected=$1
    "${adb[@]}" shell uiautomator dump /data/local/tmp/odin-smoke.xml >/dev/null
    "${adb[@]}" pull /data/local/tmp/odin-smoke.xml "$work/screen.xml" >/dev/null
    python3 - "$work/screen.xml" "$expected" <<'PY'
import sys
import xml.etree.ElementTree as ET

path, expected = sys.argv[1:]
nodes = [
    node for node in ET.parse(path).iter("node")
    if node.get("package") == "dev.odindeck.launcher"
]
focused = [
    node.get("text") for node in nodes
    if node.get("class") == "android.widget.Button" and node.get("focused") == "true"
]
headings = [node.get("text") for node in nodes if node.get("class") == "android.widget.TextView"]
if focused != [expected] or expected not in headings:
    raise SystemExit(f"Expected focus and heading {expected!r}; got focus {focused!r}, text {headings!r}")
print(f"Verified Android focus and heading: {expected}")
PY
}

assert_screen Home
"${adb[@]}" shell input keyevent KEYCODE_DPAD_LEFT
assert_screen Home
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Giochi
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Cloud
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Impostazioni
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Impostazioni
"${adb[@]}" shell input keyevent KEYCODE_DPAD_LEFT
assert_screen Cloud
