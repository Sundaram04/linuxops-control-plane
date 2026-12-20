#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: service-status.sh UNIT [UNIT ...]'; exit 0; }
(( $# >= 1 )) || die 'Supply at least one service or socket unit'
require systemctl
overall=0
for unit; do
    [[ $unit =~ ^[a-zA-Z0-9_][a-zA-Z0-9_@.-]*\.(service|socket)$ ]] ||
        die "Invalid service or socket unit: $unit"
    state=$(systemctl show -p LoadState -p ActiveState -p SubState -- "$unit") ||
        die "Cannot query $unit on the system bus"
    printf '%s\n%s\n' "$unit" "$state"
    [[ $state == *LoadState=* && $state == *ActiveState=* ]] || die "Missing state for $unit"
    state=$'\n'$state$'\n'
    if [[ $state != *$'\nLoadState=loaded\n'* || $state != *$'\nActiveState=active\n'* ]]; then
        overall=2
    fi
done
exit "$overall"
