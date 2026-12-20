#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: cleanup.sh LOGROTATE_CONFIG STATE_FILE [--dry-run]'; exit 0; }
(( $# >= 2 && $# <= 3 )) || die 'See --help'
[[ -f $1 && -r $1 ]] || die 'Logrotate configuration is missing or unreadable'
[[ ! -L $2 ]] || die 'Use a regular state file path'
options=()
if (( $# == 3 )); then
    [[ $3 == --dry-run ]] || die 'See --help'
    options+=(--debug)
fi
require logrotate stat
mode=$(stat -Lc '%a' -- "$1") || die 'Cannot inspect logrotate configuration permissions'
(( (8#$mode & 022) == 0 )) || die 'Logrotate configuration must not be group- or world-writable'
readout logrotate "${options[@]}" --state "$2" -- "$1"
