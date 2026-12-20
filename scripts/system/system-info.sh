#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || { echo 'Usage: system-info.sh'; exit 0; }
(( $# == 0 )) || die 'See --help'
require uname hostname date uptime
[[ -r /etc/os-release ]] || die '/etc/os-release unavailable'
host=$(hostname) || die 'Cannot read hostname'
timestamp=$(date -Is) || die 'Cannot read date'
printf 'Host: %s\nTimestamp: %s\n' "$host" "$timestamp"
readout uname -srmo
readout cat /etc/os-release
readout uptime
