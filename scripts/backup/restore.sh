#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: restore.sh BACKUP_BUNDLE NEW_TARGET_DIR'; exit 0; }
(( $# == 2 )) || die 'See --help'
require realpath mktemp rm tar sha256sum flock mv cp
umask 077
[[ -d $1 ]] || die 'Backup bundle directory is missing'
[[ -n $2 && $2 != */ ]] || die 'Provide a target directory without a trailing slash'
bundle=$(realpath -e -- "$1") || die 'Cannot resolve backup bundle'
target=$(realpath -m -s -- "$2") || die 'Cannot resolve restore target'
[[ ! -e $target && ! -L $target ]] || die 'Restore target already exists'
parent=$(realpath -e -- "${target%/*}/") || die 'Restore parent directory must exist'
target="$parent/${target##*/}"
[[ $target != "$bundle/"* ]] || die 'Restore target must be outside the backup bundle'
[[ ! -e $target && ! -L $target ]] || die 'Restore target already exists'

stage=$(mktemp -d -- "$parent/.linuxops-restore.XXXXXXXX") || die 'Cannot create restore staging directory'
cleanup() { rm -rf -- "$stage"; } # Only the unique, private mktemp directory.
trap cleanup EXIT
trap 'exit 3' HUP INT TERM

# Cooperate with retention when restoring from the original backup directory.
lock=${bundle%/*}/.linuxops.lock
if [[ -e $lock ]]; then
    exec {lock_fd}<"$lock" || die 'Cannot open backup lock'
    flock -s -n "$lock_fd" || die 'Backup directory is already in use'
fi
[[ -f $bundle/files.tar.gz && ! -L $bundle/files.tar.gz &&
   -f $bundle/files.sha256 && ! -L $bundle/files.sha256 ]] || die 'Backup bundle is incomplete'
cp -- "$bundle/files.tar.gz" "$stage/archive.tar.gz" || die 'Cannot read archive'
read -r expected name extra < "$bundle/files.sha256" || die 'Cannot read archive checksum'
[[ $expected =~ ^[a-f0-9]{64}$ && $name == files.tar.gz && -z $extra ]] || die 'Invalid archive checksum record'
actual=$(sha256sum < "$stage/archive.tar.gz") || die 'Cannot hash archive'
[[ ${actual%% *} == "$expected" ]] || die 'Archive checksum mismatch'

mkdir -- "$stage/restored" || die 'Cannot create extraction directory'
tar --acls --xattrs --no-same-owner --same-permissions -xzf "$stage/archive.tar.gz" -C "$stage/restored" ||
    die 'Cannot extract archive'
# GNU tar sends each archived regular file's bytes to a separate verifier.
export LINUXOPS_RESTORE_DIR="$stage/restored"
# shellcheck disable=SC2016
tar -xzf "$stage/archive.tar.gz" --to-command='
    archived=$(sha256sum) || exit 1
    restored=$(sha256sum < "$LINUXOPS_RESTORE_DIR/$TAR_FILENAME") || exit 1
    [ "$archived" = "$restored" ]
' || die 'Restored content verification failed'
mv -T -n -- "$stage/restored" "$target" || die 'Cannot publish restore target'
[[ ! -e $stage/restored ]] || die 'Restore target appeared during the operation'
printf 'Restore verified: %s\n' "$target"
