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

capture_screen() {
    "${adb[@]}" shell uiautomator dump /data/local/tmp/odin-smoke.xml >/dev/null
    "${adb[@]}" pull /data/local/tmp/odin-smoke.xml "$work/screen.xml" >/dev/null
}

assert_screen() {
    capture_screen
    python3 - "$work/screen.xml" "$1" "${2:-}" <<'PY'
import sys
import xml.etree.ElementTree as ET

path, expected, rotation = sys.argv[1:]
screen = ET.parse(path)
if rotation and screen.getroot().get("rotation") != rotation:
    raise SystemExit(f"Expected screen rotation {rotation}")
nodes = [
    node for node in screen.iter("node")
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

# Tap the visible Games button by its actual bounds, independent of resolution.
tap_point=$(python3 - "$work/screen.xml" <<'PY'
import re
import sys
import xml.etree.ElementTree as ET

for node in ET.parse(sys.argv[1]).iter("node"):
    if (node.get("package"), node.get("class"), node.get("text")) == (
        "dev.odindeck.launcher", "android.widget.Button", "Giochi"
    ):
        left, top, right, bottom = map(int, re.findall(r"\d+", node.attrib["bounds"]))
        print((left + right) // 2, (top + bottom) // 2)
        break
else:
    raise SystemExit("Games button not found")
PY
)
read -r tap_x tap_y <<< "$tap_point"
"${adb[@]}" shell input tap "$tap_x" "$tap_y"
assert_screen Giochi

# Force a configuration change and check the new rotation as well as state.
"${adb[@]}" shell cmd window user-rotation lock 1
assert_screen Giochi 1
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Cloud 1
