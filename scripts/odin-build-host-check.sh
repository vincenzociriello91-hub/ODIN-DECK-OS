#!/bin/sh
# Check the planning requirements for a complete x86_64 Android build.
set -eu

build_dir=${1:-.}
arch=$(uname -m)
system=$(uname -s)
free_kib=$(df -Pk "$build_dir" | awk 'NR == 2 {print $4}')
ram_kib=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
if [ -r /sys/fs/cgroup/memory.max ]; then
    cgroup_bytes=$(cat /sys/fs/cgroup/memory.max)
    case "$cgroup_bytes" in
        ''|*[!0-9]*) ;;
        *)
            cgroup_kib=$((cgroup_bytes / 1024))
            if [ "$cgroup_kib" -lt "$ram_kib" ]; then
                ram_kib=$cgroup_kib
            fi
            ;;
    esac
fi

printf 'Host: %s %s\nRAM available to the host or container: %s KiB\nFree disk at %s: %s KiB\n' \
    "$system" "$arch" "$ram_kib" "$build_dir" "$free_kib"

# Approximate 64 GB RAM and 400 GB free disk planning figures.
if [ "$system" != Linux ] || [ "$arch" != x86_64 ] ||
    [ "$ram_kib" -lt 62500000 ] || [ "$free_kib" -lt 390625000 ]; then
    printf '%s\n' 'Host does not meet the ROM build planning requirements.' >&2
    exit 1
fi

printf '%s\n' 'Host meets the measured requirements. Verify runtime, network, cost and build authorization separately.'
