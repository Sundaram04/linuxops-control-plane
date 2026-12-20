#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "${BASH_SOURCE[0]%/*}/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
backup="$root/scripts/backup/backup.sh"
restore="$root/scripts/backup/restore.sh"
expect_error() {
    local code=0
    bash "$@" > "$work/result" 2>&1 || code=$?
    if [[ $code != 3 ]]; then cat "$work/result" >&2; return 1; fi
}

mkdir -p "$work/source/sub directory" "$work/archives"
printf 'linuxops recovery test\n' > "$work/source/sub directory/payload"
chmod 0640 "$work/source/sub directory/payload"
ln -s 'sub directory/payload' "$work/source/link"
ln "$work/source/sub directory/payload" "$work/source/hardlink"
cp "$work/source/sub directory/payload" "$work/expected"
bash "$backup" "$work/source" "$work/archives" 2
bundles=("$work/archives"/backup-*)
[[ ${#bundles[@]} == 1 ]]
bundle=${bundles[0]}
printf 'changed original\n' > "$work/source/sub directory/payload"
bash "$restore" "$bundle" "$work/restored"
cmp "$work/expected" "$work/restored/sub directory/payload"
[[ $(stat -c %a "$work/restored/sub directory/payload") == 640 ]]
[[ $(readlink "$work/restored/link") == 'sub directory/payload' ]]
[[ "$work/restored/hardlink" -ef "$work/restored/sub directory/payload" ]]
expect_error "$restore" "$bundle" "$work/source"
grep -Fx 'changed original' "$work/source/sub directory/payload"
expect_error "$backup" "$work/missing" "$work/archives"
expect_error "$backup" "$work/source" "$work/source/sub directory"
mkdir "$work/incomplete"
expect_error "$restore" "$work/incomplete" "$work/partial"
[[ ! -e $work/partial ]]
printf 'corruption' >> "$bundle/files.tar.gz"
expect_error "$restore" "$bundle" "$work/corrupt"
grep -F 'Archive checksum mismatch' "$work/result"
[[ ! -e $work/corrupt ]]
bash "$backup" "$work/source" "$work/archives" 1
bundles=("$work/archives"/backup-*)
[[ ${#bundles[@]} == 1 && ! -e $bundle ]]
bash "$restore" "${bundles[0]}" "$work/after-retention"
grep -Fx 'changed original' "$work/after-retention/sub directory/payload"
echo 'PASS backup integrity, permissions, links, no overwrite, corruption, and retention'
