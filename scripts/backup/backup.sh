#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: backup.sh SOURCE_DIR EXISTING_BACKUP_DIR [KEEP_COUNT]'; exit 0; }
(( $# >= 2 && $# <= 3 )) || die 'See --help'
require date realpath mktemp tar sha256sum flock mv rm rmdir
umask 077
stage=''
finish() {
    local status=$?
    if [[ -n $stage ]]; then
        rm -f -- "$stage/files.tar.gz" "$stage/files.sha256"
        rmdir -- "$stage" || status=3
    fi
    if (( status != 0 )); then
        printf '%s backup failed (exit %d)\n' "$(date -Is)" "$status" >&2
    fi
}
trap finish EXIT
trap 'exit 3' HUP INT TERM
keep=${3:-7}
[[ $keep =~ ^[1-9][0-9]{0,2}$ ]] || die 'KEEP_COUNT must be 1-999'
[[ -d $1 && -r $1 && -x $1 ]] || die "Source directory missing or unreadable: $1"
[[ -d $2 && -w $2 && -x $2 ]] || die "Backup directory missing or unwritable: $2"
src=$(realpath -e -- "$1") || die 'Cannot resolve source path'
dest=$(realpath -e -- "$2") || die 'Cannot resolve backup path'
[[ $src != / && $dest != / && $dest != "$src" && $dest != "$src/"* && $src != "$dest/"* ]] ||
    die 'Use separate source and backup directories with neither inside the other'
printf '%s backup start: %s\n' "$(date -Is)" "$src"

exec {lock_fd}>>"$dest/.linuxops.lock" || die 'Cannot open backup lock'
flock -n "$lock_fd" || die 'Backup directory is already in use'
stage=$(mktemp -d -- "$dest/.linuxops-staging.XXXXXXXX") || die 'Cannot create staging directory'
stamp=$(date -u +%Y%m%dT%H%M%S.%NZ) || die 'Cannot read backup timestamp'
bundle="$dest/backup-$stamp"
tar --acls --xattrs --one-file-system -czf "$stage/files.tar.gz" -C "$src" . ||
    die 'Cannot create archive; check file access and quiesce writers'
(cd "$stage" && sha256sum files.tar.gz > files.sha256 && sha256sum --check --strict files.sha256) ||
    die 'Cannot verify archive checksum'
tar -tzf "$stage/files.tar.gz" >/dev/null || die 'Cannot read back archive'
mv -T -n -- "$stage" "$bundle" || die 'Cannot publish backup'
[[ ! -e $stage ]] || die 'Backup name already exists'
stage=''
printf '%s backup published: %s\n' "$(date -Is)" "$bundle"

# UTC names sort chronologically. Retain only complete bundles made by this tool.
export LC_ALL=C
shopt -s nullglob dotglob
bundles=()
for entry in "$dest"/backup-*; do
    [[ ${entry##*/} =~ ^backup-[0-9]{8}T[0-9]{6}\.[0-9]{9}Z$ && -d $entry && ! -L $entry ]] || continue
    members=("$entry"/*)
    (( ${#members[@]} == 2 )) || continue
    [[ -f $entry/files.tar.gz && ! -L $entry/files.tar.gz &&
       -f $entry/files.sha256 && ! -L $entry/files.sha256 ]] || continue
    bundles+=("$entry")
done
for ((index=0; index<${#bundles[@]}-keep; index++)); do
    old=${bundles[index]}
    if ! rm -- "$old/files.tar.gz" "$old/files.sha256" || ! rmdir -- "$old"; then
        die "New backup is published, but retention failed at $old"
    fi
    printf '%s expired backup: %s\n' "$(date -Is)" "$old"
done
printf '%s backup complete\n' "$(date -Is)"
