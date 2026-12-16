#!/usr/bin/env bash
set -euo pipefail
[[ ${1:-} != --help ]] || { echo 'Usage: lab-heartbeat.sh [--once]'; exit 0; }
if (( $# > 1 )) || [[ ${1:---once} != --once ]]; then
    echo 'ERROR: See --help' >&2
    exit 3
fi
heartbeat() {
    local stamp
    stamp=$(date -Is) || return 3
    printf 'linuxops heartbeat at %s\n' "$stamp"
}
heartbeat
if (( $# == 1 )); then exit 0; fi
# systemd sends TERM to the entire cgroup, including the sleep process.
trap 'exit 0' TERM INT
while sleep 30; do
    heartbeat
done
