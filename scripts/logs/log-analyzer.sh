#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
usage() {
    echo 'Usage: log-analyzer.sh MODE [SINCE [UNTIL]]'
    echo 'Modes: errors, failed-services, auth, or unit UNIT [SINCE [UNTIL]]'
    echo 'Use journalctl time expressions such as "2 hours ago". Default: today through now.'
}
[[ ${1:-} != --help ]] || { usage; exit 0; }
(( $# >= 1 )) || die 'See --help'
mode=$1; shift
filters=()
pattern=''
case $mode in
    errors) filters=(-p err) ;;
    failed-services) pattern='Failed (to|with result)|Main process exited|Failed at step' ;;
    auth)
        filters=(-u ssh.service -u ssh.socket)
        pattern='Failed password|Invalid user|authentication failure|Failed publickey' ;;
    unit)
        [[ ${1:-} =~ ^[a-zA-Z0-9_][a-zA-Z0-9_@.-]*\.(service|socket|timer)$ ]] || die 'Expected an exact service, socket, or timer unit'
        filters=(-u "$1"); shift ;;
    *) die "Unknown mode: $mode" ;;
esac
(( $# <= 2 )) || die 'Too many time arguments'
require journalctl
# journalctl returns 1 on an empty --grep match. Query first so access and query
# errors remain distinguishable from an empty set of visible matching entries.
if [[ -n $pattern ]]; then
    require awk
    journalctl --no-pager -o short-iso --since="${1:-today}" --until="${2:-now}" "${filters[@]}" |
        LINUXOPS_LOG_PATTERN="$pattern" awk '
            BEGIN { pattern=tolower(ENVIRON["LINUXOPS_LOG_PATTERN"]) }
            tolower($0) ~ pattern {print; found++}
            END {if (!found) print "No matching entries in the visible journal."}
        ' || die 'Could not search the journal'
else
    readout journalctl --no-pager -o short-iso --since="${1:-today}" --until="${2:-now}" "${filters[@]}"
fi
