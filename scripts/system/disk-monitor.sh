#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || {
    echo 'Usage: disk-monitor.sh [WARN_PCT [CRIT_PCT [EXCLUDE_MOUNT_ERE [PATH]]]]'
    exit 0
}
(( $# <= 4 )) || die 'See --help'
limits "${1:-}" "${2:-}"
exclude=${3-^/(run|dev|sys|proc|snap)(/|$)}
require df awk
targets=()
(( $# < 4 )) || targets+=("$4")
# GNU df exposes usage and inode counters for each filesystem in one snapshot.
table=$(LC_ALL=C df -k --output=source,size,used,avail,pcent,itotal,iused,iavail,ipcent,target -- "${targets[@]}") ||
    die 'Cannot read filesystem usage'
result=$(LINUXOPS_DISK_EXCLUDE="$exclude" awk '
    BEGIN {
        pattern=ENVIRON["LINUXOPS_DISK_EXCLUDE"]; unused=("" ~ pattern)
        number="[0-9-]+[[:space:]]+"
        percent="([0-9]+%|-)[[:space:]]+"
        counters="[[:space:]]+" number number number percent number number number percent
    }
    NR==1 {print; next}
    match($0, counters) {
        mount=substr($0, RSTART+RLENGTH)
        if (pattern!="" && mount ~ pattern) next
        columns=substr($0, RSTART, RLENGTH)
        sub(/^[[:space:]]+/, "", columns)
        split(columns, fields, /[[:space:]]+/)
        print; found++
        for (i=4;i<=8;i+=4) {
            if (fields[i] ~ /^[0-9]+%$/) {
                value=fields[i]+0; measured++
                if (value>max) max=value
            }
        }
    }
    END {
        if (!found || !measured) exit 1
        printf "%d\n",max
    }' <<< "$table") || die 'No disk usage available or invalid exclusion pattern'
printf '%s\n' "${result%$'\n'*}"
severity "${result##*$'\n'}"
