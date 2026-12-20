#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || {
    echo 'Usage: system-health.sh [WARN_PCT [CRIT_PCT]]'
    echo 'Set HEALTH_SSH_UNIT and HEALTH_APP_UNIT to override service names.'
    exit 0
}
(( $# <= 2 )) || die 'See --help'
limits "${1:-}" "${2:-}"
require bash
here=${BASH_SOURCE[0]%/*}
overall=0
check() {
    local label=$1 status=0
    shift
    printf '\n%s\n' "$label"
    bash "$@" || status=$?
    if (( status > 3 )); then status=3; fi
    if (( status > overall )); then overall=$status; fi
}

echo 'LINUX SERVER HEALTH REPORT'
check 'System' "$here/system-info.sh"
check 'CPU' "$here/cpu-monitor.sh" "$warning" "$critical"
check 'Memory' "$here/memory-monitor.sh" "$warning" "$critical"
check 'Disk and inodes' "$here/disk-monitor.sh" "$warning" "$critical" '' /
check 'Processes' "$here/process-monitor.sh"
check 'Network' "$here/network-monitor.sh"
check 'Services' "$here/../services/service-health-check.sh"
labels=(HEALTHY WARNING CRITICAL ERROR)
printf '\nOverall status: %s\n' "${labels[overall]}"
exit "$overall"
