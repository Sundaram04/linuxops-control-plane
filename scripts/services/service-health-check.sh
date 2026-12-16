#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../lib/common.sh
source "${BASH_SOURCE[0]%/*}/../lib/common.sh"
[[ ${1:-} != --help ]] || { echo 'Usage: [HEALTH_SSH_UNIT=UNIT] [HEALTH_APP_UNIT=UNIT] service-health-check.sh'; exit 0; }
(( $# == 0 )) || die 'See --help'
require bash
status_script="${BASH_SOURCE[0]%/*}/service-status.sh"
ssh_status=0
if [[ -n ${HEALTH_SSH_UNIT:-} ]]; then
    bash "$status_script" "$HEALTH_SSH_UNIT" || ssh_status=$?
else
    # Ubuntu can accept SSH through the active socket before the service starts.
    bash "$status_script" ssh.socket || ssh_status=$?
    if (( ssh_status == 2 )); then
        ssh_status=0
        bash "$status_script" ssh.service || ssh_status=$?
    fi
fi
app_status=0
bash "$status_script" "${HEALTH_APP_UNIT:-linuxops-heartbeat.service}" || app_status=$?
if (( app_status > ssh_status )); then exit "$app_status"; fi
exit "$ssh_status"
