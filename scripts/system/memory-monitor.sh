#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || { echo 'Usage: memory-monitor.sh [WARN_PCT [CRIT_PCT]]'; exit 0; }
(( $# <= 2 )) || die 'See --help'
limits "${1:-}" "${2:-}"
require awk
[[ -r /proc/meminfo ]] || die '/proc/meminfo unavailable'
sample=$(awk '
    /^(MemTotal|MemAvailable|MemFree|SwapTotal|SwapFree):/ {values[$1]=$2}
    END {
        if (length(values)!=5 || values["MemTotal:"]<=0) exit 1
        print values["MemTotal:"],values["MemAvailable:"],values["MemFree:"],
              values["SwapTotal:"],values["SwapFree:"]
    }' /proc/meminfo) || die 'Incomplete memory data'
read -r total available free swap_total swap_free <<< "$sample"
used=$((total-available))
pct=$((used*100/total))
printf 'Memory (KiB)\nTotal: %s\nUsed (total minus available): %s\nAvailable: %s\nFree: %s\nUtilization: %s%%\nSwap used: %s / %s\n' \
    "$total" "$used" "$available" "$free" "$pct" "$((swap_total-swap_free))" "$swap_total"
severity "$pct"
