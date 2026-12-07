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
    python3 - "$work/screen.xml" "$1" "${2:-}" "${3:-$1}" <<'PY'
import sys
import xml.etree.ElementTree as ET

path, expected, rotation, expected_focus = sys.argv[1:]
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
# Restoring focus may scroll the section title above the viewport.
section_visible = expected in headings or (
    expected == "Giochi"
    and expected_focus != expected
    and "Premi giù per scegliere un gioco. Premi Y per fissarlo o rimuoverlo dai preferiti." in headings
)
if focused != [expected_focus] or not section_visible:
    raise SystemExit(f"Expected focus {expected_focus!r} and heading {expected!r}; got {focused!r}, {headings!r}")
print(f"Verified Android focus {expected_focus} and section {expected}")
PY
}

# Focus can return ahead of the asynchronous package-removal notification.
wait_for_games_tab() {
    assert_screen Giochi 1 || assert_screen Giochi 1 || assert_screen Giochi 1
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

# Standalone APKs with framework activities and no compiled code.
build_tools="$sdk/build-tools/34.0.0"
keytool -genkeypair -keystore "$work/fixture.p12" -storetype PKCS12 \
    -storepass fixture-test -alias fixture -keyalg RSA -keysize 2048 \
    -validity 2 -dname 'CN=Ephemeral Android Test Fixture' >/dev/null 2>&1

install_fixture() {
    local package=$1 label=$2 category=$3
    cat > "$work/AndroidManifest.xml" <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="$package">
    <application android:label="$label" android:appCategory="$category" android:hasCode="false">
        <activity android:name="android.app.Activity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
XML
    "$build_tools/aapt2" link --manifest "$work/AndroidManifest.xml" \
        --min-sdk-version 26 --target-sdk-version 34 \
        -I "$sdk/platforms/android-35/android.jar" -o "$work/fixture-unsigned.apk"
    "$build_tools/apksigner" sign --ks "$work/fixture.p12" --ks-pass pass:fixture-test \
        --out "$work/fixture.apk" "$work/fixture-unsigned.apk"
    "${adb[@]}" install --no-incremental "$work/fixture.apk"
}

# Install out of order to distinguish alphabetic sorting from discovery order.
install_fixture dev.odindeck.testgame 'Gioco di prova' game
install_fixture dev.odindeck.testutility 'App normale' productivity
install_fixture dev.odindeck.testalternate 'Altro gioco' game
"${adb[@]}" shell input keyevent KEYCODE_DPAD_LEFT
assert_screen Giochi 1
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Altro gioco'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Gioco di prova'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Gioco di prova'
if grep -Fq 'App normale' "$work/screen.xml"; then
    echo 'Non-game fixture appeared in the catalog' >&2
    exit 1
fi
"${adb[@]}" shell input keyevent KEYCODE_DPAD_CENTER
capture_screen
python3 - "$work/screen.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET

assert any(node.get("package") == "dev.odindeck.testgame"
           for node in ET.parse(sys.argv[1]).iter("node")), "Fixture game did not open"
print("Verified that the fixture game opens from the catalog")
PY
"${adb[@]}" shell input keyevent KEYCODE_BACK
assert_screen Giochi 1 'Gioco di prova'
# Removing the active game must return to the tab, with the remaining game usable.
"${adb[@]}" shell input keyevent KEYCODE_DPAD_CENTER
capture_screen
grep -Fq 'package="dev.odindeck.testgame"' "$work/screen.xml"
"${adb[@]}" uninstall dev.odindeck.testgame
if "${adb[@]}" shell pm path dev.odindeck.testgame | grep -q '^package:'; then
    echo 'Fixture package is still installed after uninstall' >&2
    exit 1
fi
wait_for_games_tab
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Altro gioco'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_UP
assert_screen Giochi 1

wait_for_fixture_in_catalog() {
    local attempt
    for attempt in 1 2 3; do
        capture_screen || return
        if grep -Fq 'text="Gioco di prova"' "$work/screen.xml"; then
            return
        fi
    done
    echo 'Reinstalled fixture did not appear in the catalog' >&2
    return 1
}

# Pin the second game and confirm it moves first while keeping controller focus.
install_fixture dev.odindeck.testgame 'Gioco di prova' game
wait_for_fixture_in_catalog
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Altro gioco'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Gioco di prova'
"${adb[@]}" shell input keyevent KEYCODE_BUTTON_Y
assert_screen Giochi 1 '★ Gioco di prova'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_UP
assert_screen Giochi 1
"${adb[@]}" shell am force-stop dev.odindeck.launcher
"${adb[@]}" shell am start -W -n dev.odindeck.launcher/.LauncherActivity
assert_screen Home 1
"${adb[@]}" shell input keyevent KEYCODE_DPAD_RIGHT
assert_screen Giochi 1
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 '★ Gioco di prova'
"${adb[@]}" uninstall dev.odindeck.testgame
wait_for_games_tab
install_fixture dev.odindeck.testgame 'Gioco di prova' game
wait_for_fixture_in_catalog
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Altro gioco'
"${adb[@]}" shell input keyevent KEYCODE_DPAD_DOWN
assert_screen Giochi 1 'Gioco di prova'
