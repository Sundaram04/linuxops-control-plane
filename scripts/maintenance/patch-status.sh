#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || {
    echo 'Usage: patch-status.sh [--apply PATCH_LOG]'
    echo 'Default: inspect cached APT package metadata and reboot markers.'
    exit 0
}
if (( $# )); then
    [[ $# == 2 && $1 == --apply && -n $2 ]] || die 'See --help'
    require apt-get dpkg date
    elevate=()
    if (( EUID != 0 )); then require sudo; elevate=(sudo); fi
    umask 077
    [[ ! -L $2 && ( ! -e $2 || -f $2 ) ]] || die 'Choose a regular patch log path'
    exec {log_fd}>>"$2" || die 'Cannot open patch log'
    printf '%s patch review started\n' "$(date -Is)" >&"$log_fd"
    result=FAILED
    record() { printf '%s patch operation %s\n' "$(date -Is)" "$result" >&"$log_fd"; }
    trap record EXIT
    readout "${elevate[@]}" apt-get update --error-on=any
    readout apt-get --simulate --no-remove upgrade
    printf 'Review the plan. Enter PATCH to proceed to APT confirmation: '
    if ! read -r reply || [[ $reply != PATCH ]]; then
        result=CANCELLED
        die 'Patch cancelled'
    fi
    readout "${elevate[@]}" apt-get --no-remove upgrade
    audit=$(dpkg --audit) || die 'Cannot audit package state after patching'
    if [[ -n $audit ]]; then
        printf '%s\n' "$audit" >&2
        die 'Package audit reported problems after patching'
    fi
    result=SUCCEEDED
else
    [[ -x /usr/bin/python3 ]] || die 'Install python3 and python3-apt'
    /usr/bin/python3 - <<'PY' || die 'Cannot inspect cached APT metadata'
import sys
try:
    import apt
except ImportError:
    sys.exit("Install the Ubuntu python3-apt package.")

def read_security_archive(os_release_path="/etc/os-release"):
    codename = ""
    try:
        with open(os_release_path, encoding="utf-8") as handle:
            for line in handle:
                line = line.strip()
                if line.startswith("VERSION_CODENAME="):
                    codename = line.split("=", 1)[1].strip().strip('"').strip("'")
                    break
                if line.startswith("UBUNTU_CODENAME=") and not codename:
                    codename = line.split("=", 1)[1].strip().strip('"').strip("'")
    except OSError:
        pass
    return f"{codename}-security" if codename else ""

security_archive = read_security_archive()

with apt.Cache() as cache:
    count = 0
    for package in cache:
        if not package.is_upgradable or not package.candidate:
            continue
        candidate = package.candidate
        security = any(
            origin.trusted
            and origin.origin == "Ubuntu"
            and (
                origin.archive == security_archive
                if security_archive
                else origin.archive.endswith("-security")
            )
            for origin in candidate.origins
        )
        label = "ubuntu-security" if security else "other-or-unknown"
        print(f"{package.name}\t{package.installed.version}\t{candidate.version}\t{label}")
        count += 1
    print(f"Cached upgrade candidates: {count}")
PY
fi
if [[ -f /run/reboot-required ]]; then
    printf '%s\n' 'Reboot required by installed packages'
    if [[ -r /run/reboot-required.pkgs ]]; then readout cat /run/reboot-required.pkgs; fi
else
    printf '%s\n' 'No reboot-required marker present'
fi
