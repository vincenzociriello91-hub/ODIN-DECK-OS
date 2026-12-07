#!/bin/sh
# Read-only Android inventory. Run with sh on Termux or on a host with ADB.

case "${1-}" in
    --help|-h)
        printf '%s\n' 'Usage: sh odin2portal-audit.sh {--local|--adb}'
        exit 0
        ;;
    --local)
        command -v getprop >/dev/null 2>&1 || {
            printf '%s\n' 'Android getprop unavailable. Run --local in Termux.' >&2
            exit 1
        }
        set -- sh -s
        ;;
    --adb)
        command -v adb >/dev/null 2>&1 || {
            printf '%s\n' 'ADB unavailable. Install Android platform-tools on the host.' >&2
            exit 1
        }
        # USB only. ADB refuses to select when multiple USB devices are present.
        set -- adb -d shell -T sh -s
        ;;
    *)
        printf '%s\n' 'Choose --local or --adb. Use --help for usage.' >&2
        exit 2
        ;;
esac

if "$@" 2>/dev/null <<'ANDROID'
# Never relay raw values or diagnostics from device commands.
device=$(getprop ro.product.device 2>/dev/null)
model=$(getprop ro.product.model 2>/dev/null)
case "$device:$model" in
    odin2portal:*|*:Odin2Portal) ;;
    *:'AYN Odin2 Portal'|*:'Odin2 Portal'|*:'AYN Odin 2 Portal'|*:'Odin 2 Portal') ;;
    *) exit 3 ;;
esac

printf '%s\n' 'device=odin2portal'
report_enum() {
    label=$1
    value=$(getprop "$2" 2>/dev/null)
    shift 2
    for allowed in "$@"; do
        if [ "$value" = "$allowed" ]; then
            printf '%s=%s\n' "$label" "$allowed"
            return
        fi
    done
    printf '%s=unknown\n' "$label"
}

report_enum android_release ro.build.version.release 13 14 15 16 17
report_enum first_api ro.product.first_api_level 30 31 32 33 34 35 36 37
report_enum ab_update ro.build.ab_update true false
report_enum virtual_ab ro.virtual_ab.enabled true false
report_enum slot ro.boot.slot_suffix _a _b
report_enum verified_boot ro.boot.verifiedbootstate green yellow orange red
report_enum vbmeta_device_state ro.boot.vbmeta.device_state locked unlocked
report_enum verity_mode ro.boot.veritymode enforcing eio disabled

# Numeric aggregates only. Do not collect per-process statistics or swap paths.
memory=$(awk '
    $1 ~ /^(MemTotal|MemAvailable|SwapTotal|SwapFree):$/ &&
    $2 ~ /^[0-9]+$/ && $3 == "kB" { values[$1] = $2 }
    END {
        printf "memory.total_kib=%s\n", ("MemTotal:" in values ? values["MemTotal:"] : "unknown")
        printf "memory.available_kib=%s\n", ("MemAvailable:" in values ? values["MemAvailable:"] : "unknown")
        printf "memory.swap_total_kib=%s\n", ("SwapTotal:" in values ? values["SwapTotal:"] : "unknown")
        printf "memory.swap_free_kib=%s\n", ("SwapFree:" in values ? values["SwapFree:"] : "unknown")
    }
' /proc/meminfo) || memory=''
printf '%s\n' "${memory:-memory.status=unavailable}"

pressure=$(awk '
    $1 == "some" || $1 == "full" {
        for (i = 2; i <= NF; i++) {
            if ($i ~ /^avg10=[0-9]+(\.[0-9]+)?$/)
                printf "memory.pressure_%s_avg10_pct=%s\n", $1, substr($i, 7)
        }
    }
' /proc/pressure/memory) || pressure=''
printf '%s\n' "${pressure:-memory.pressure_status=unavailable}"

# Check only fixed names. An inaccessible or absent entry remains unconfirmed.
for partition in boot init_boot vendor_boot recovery dtbo vbmeta vbmeta_system super; do
    for suffix in '' _a _b; do
        name=$partition$suffix
        if [ -e "/dev/block/by-name/$name" ] || [ -L "/dev/block/by-name/$name" ]; then
            printf 'partition.%s=visible\n' "$name"
        else
            printf 'partition.%s=unconfirmed\n' "$name"
        fi
    done
done

# Android framework declarations are evidence of exposure, not hardware tests.
for feature in gamepad vulkan.level audio.output wifi; do
    result=$(pm has-feature "android.hardware.$feature" 2>/dev/null)
    case "$result" in
        true|false) printf 'feature.%s=%s\n' "$feature" "$result" ;;
        *) printf 'feature.%s=unknown\n' "$feature" ;;
    esac
done
ANDROID
then
    exit 0
else
    status=$?
    if [ "$status" -eq 3 ]; then
        printf '%s\n' 'Device identity did not match Odin2 Portal. No inventory collected.' >&2
    else
        printf '%s\n' 'Inventory failed. For ADB, check that exactly one authorized USB device is connected.' >&2
    fi
    exit 1
fi
