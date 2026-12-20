#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: scheduled-job.sh ABS_LOG ABS_LOCK ABS_COMMAND [ARG ...]'; exit 0; }
(( $# >= 3 )) || die 'See --help'
[[ $1 == /* && $2 == /* && $3 == /* && $1 != "$2" && ! -L $1 && ! -L $2 ]] ||
    die 'Use distinct absolute log and lock paths and an absolute command'
require date flock
umask 077
log=$1
lock=$2
shift 2
record() {
    local stamp
    stamp=$(date -Is) || die 'Cannot read current time'
    printf '%s %s\n' "$stamp" "$*" >> "$log" || die "Cannot append to $log"
}
exec {lock_fd}>>"$lock" || die "Cannot open lock: $lock"
status=0
flock -E 75 -n "$lock_fd" || status=$?
case $status in
    75) record "SKIP (lock held): $1"; exit 75 ;;
    0) ;;
    *) die "Could not acquire lock (exit $status): $lock" ;;
esac
record "START: $*"
"$@" >> "$log" 2>&1 || status=$?
record "END exit=$status: $*"
exit "$status"
