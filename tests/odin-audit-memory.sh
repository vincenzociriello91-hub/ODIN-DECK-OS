#!/bin/sh
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
audit=$repo/scripts/odin2portal-audit.sh
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT

cat > "$fixture/getprop" <<'STUB'
#!/bin/sh
case "$1" in
    ro.product.device) printf '%s\n' "${TEST_ODIN_DEVICE:-odin2portal}" ;;
    ro.build.version.release) printf '%s\n' 13 ;;
esac
STUB
cat > "$fixture/pm" <<'STUB'
#!/bin/sh
printf '%s\n' false
STUB
cat > "$fixture/adb" <<'STUB'
#!/bin/sh
test "$*" = '-d shell -T sh -s' || exit 98
if [ "${TEST_ODIN_TRANSPORT:-ok}" = failed ]; then
    printf '%s\n' 'PRIVATE_TRANSPORT_TEXT' >&2
    exit 1
fi
exec sh -s
STUB
cat > "$fixture/awk" <<'STUB'
#!/bin/sh
case "$2" in
    /proc/meminfo)
        [ "${TEST_ODIN_MEMORY:-ok}" = ok ] || exit 1
        printf '%s\n' 'MemTotal: 7850000 kB' 'MemAvailable: 2460000 kB' \
            'SwapTotal: 2097152 kB' 'SwapFree: invalid kB' 'PRIVATE_FIELD: 987 kB' |
            command -p awk "$1"
        ;;
    /proc/pressure/memory)
        [ "${TEST_ODIN_PSI:-ok}" = ok ] || exit 1
        printf '%s\n' 'some avg10=2.50 avg60=2.10 avg300=0.90 total=4000' \
            'full avg10=0.00 total=98' | command -p awk "$1"
        ;;
    *) exit 99 ;;
esac
STUB
chmod +x "$fixture/getprop" "$fixture/pm" "$fixture/adb" "$fixture/awk"
export PATH="$fixture:$PATH"

sh -n "$audit"
sh "$audit" --local > "$fixture/local"
sh "$audit" --adb > "$fixture/usb"
cmp "$fixture/local" "$fixture/usb"

for expected in device=odin2portal android_release=13 memory.total_kib=7850000 \
    memory.available_kib=2460000 memory.swap_total_kib=2097152 memory.swap_free_kib=unknown \
    memory.pressure_some_avg10_pct=2.50 memory.pressure_full_avg10_pct=0.00; do
    grep -Fx "$expected" "$fixture/local" >/dev/null
done
if grep -q PRIVATE_FIELD "$fixture/local"; then
    exit 1
fi

TEST_ODIN_MEMORY=failed TEST_ODIN_PSI=failed sh "$audit" --adb > "$fixture/unavailable"
grep -Fx 'memory.status=unavailable' "$fixture/unavailable" >/dev/null
grep -Fx 'memory.pressure_status=unavailable' "$fixture/unavailable" >/dev/null

if TEST_ODIN_DEVICE=odin2 sh "$audit" --local > "$fixture/rejected" 2> "$fixture/error"; then
    exit 1
fi
test ! -s "$fixture/rejected"
grep -F 'Device identity did not match' "$fixture/error" >/dev/null

if TEST_ODIN_TRANSPORT=failed sh "$audit" --adb > "$fixture/rejected" 2> "$fixture/error"; then
    exit 1
fi
test ! -s "$fixture/rejected"
grep -Fx 'Inventory failed. For ADB, check that exactly one authorized USB device is connected.' "$fixture/error" >/dev/null

printf '%s\n' 'Odin audit: Termux/ADB, memory and PSI, privacy and failure cases passed.'
