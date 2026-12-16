#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || { echo 'Usage: network-monitor.sh'; exit 0; }
(( $# == 0 )) || die 'See --help'
require ip ss awk
[[ -r /proc/net/dev ]] || die '/proc/net/dev unavailable'
printf '%s\n' 'Interfaces and addresses'
readout ip -br address
printf '\n%s\n' 'Interface counters (bytes, packets, errors, drops)'
# shellcheck disable=SC2016
readout awk -F ':' 'NR>2 {
    name=$1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
    gsub(/^[[:space:]]+/, "", $2)
    split($2, counters, /[[:space:]]+/)
    print name, "RX", counters[1], counters[2], counters[3], counters[4],
                "TX", counters[9], counters[10], counters[11], counters[12]
    n++
} END {if (!n) exit 1}' /proc/net/dev
printf '\n%s\n' 'Listening TCP and UDP sockets'
readout ss -lntu
printf '\n%s\n' 'Default IPv4 and IPv6 routes'
readout ip -4 route show default
readout ip -6 route show default
