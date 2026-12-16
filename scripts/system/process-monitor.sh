#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"

[[ ${1:-} != --help ]] || { echo 'Usage: process-monitor.sh [TOP_N]'; exit 0; }
(( $# <= 1 )) || die 'See --help'
count=${1:-10}
[[ $count =~ ^[1-9][0-9]{0,2}$ ]] || die 'TOP_N must be 1–999'
require ps sed
# sed reads the whole output, so ps never fails with SIGPIPE.
LC_ALL=C COLUMNS=160 LINES=1000 ps -eo pid,user,stat,pcpu,pmem,comm --sort=-pcpu | sed -n "1,$((count+1))p" ||
    die 'Cannot read process table'
