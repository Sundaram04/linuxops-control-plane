#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: package-audit.sh [PACKAGE ...]'; exit 0; }
for package; do
    [[ $package =~ ^[a-z0-9][a-z0-9+.-]+(:[a-z0-9-]+)?$ ]] || die "Invalid package name: $package"
done
require dpkg-query apt-cache date
printf 'Package audit at %s\n' "$(date -Is)"
# shellcheck disable=SC2016
readout dpkg-query -W -f='${binary:Package}\t${Version}\t${db:Status-Abbrev}\n' -- "$@"
if (( $# )); then readout apt-cache policy "$@"; fi
