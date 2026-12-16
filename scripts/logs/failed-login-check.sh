#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || {
    echo 'Usage: failed-login-check.sh [SINCE [UNTIL]] | --file AUTH_LOG | --auth-log'
    exit 0
}
if [[ ${1:-} == --file || ${1:-} == --auth-log ]]; then
    if [[ $1 == --file ]]; then
        (( $# == 2 )) || die 'Supply a log file'
        file=$2
    else
        (( $# == 1 )) || die 'See --help'
        file=/var/log/auth.log
    fi
    [[ -f $file && -r $file ]] || die "Auth log missing or unreadable: $file"
    require awk
    # shellcheck disable=SC2016
    readout awk '
        tolower($0) ~ /sshd/ && tolower($0) ~ /failed password|invalid user|authentication failure|failed publickey/ {
            print; events++
        }
        END {printf "Matching log lines: %d\n",events}
    ' < "$file" || die "Cannot read auth log: $file"
else
    (( $# <= 2 )) || die 'See --help'
    require bash awk
    bash "${BASH_SOURCE[0]%/*}/log-analyzer.sh" auth "$@" |
        awk '!/^No matching entries in the visible journal[.]$/ {print; events++}
            END {printf "Matching journal lines: %d\n",events}' ||
        die 'Could not count SSH authentication log lines'
fi
