#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || { echo 'Usage: cpu-monitor.sh [WARN_PCT [CRIT_PCT [SECONDS]]]'; exit 0; }
(( $# <= 3 )) || die 'See --help'
limits "${1:-}" "${2:-}"
interval=${3:-1}
[[ $interval =~ ^([1-9]|[12][0-9]|30)$ ]] || die 'SECONDS must be 1–30'
require awk sleep nproc
[[ -r /proc/stat && -r /proc/loadavg ]] || die 'CPU procfs data unavailable'

snapshot() {
    # guest/guest_nice are already included in user/nice.
    awk '$1=="cpu" && NF>=9 {
        printf "%.0f %.0f\n", $2+$3+$4+$5+$6+$7+$8+$9, $5+$6
        found=1; exit
    } END {if (!found) exit 1}' /proc/stat
}
sample=$(snapshot) || die 'Cannot take first CPU sample'
read -r total_before idle_before <<< "$sample"
readout sleep "$interval"
sample=$(snapshot) || die 'Cannot take second CPU sample'
read -r total_after idle_after <<< "$sample"
total=$((total_after-total_before))
idle=$((idle_after-idle_before))
(( total > 0 && idle >= 0 && idle <= total )) || die 'Invalid CPU counter delta'
pct=$(((total-idle)*100/total))
read -r load1 load5 load15 _ < /proc/loadavg || die 'Cannot read load average'
cores=$(nproc) || die 'Cannot count available CPUs'
printf 'CPU usage: %s%%\nLoad average: %s %s %s\nAvailable CPUs: %s\n' "$pct" "$load1" "$load5" "$load15" "$cores"
readout bash "${BASH_SOURCE[0]%/*}/process-monitor.sh" 5
severity "$pct"
