#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "${BASH_SOURCE[0]%/*}/.." && pwd)
s="$root/scripts"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

check() {
    local expected=$1 pattern=$2 status=0
    shift 2
    "$@" > "$work/out" 2>&1 || status=$?
    if [[ $status != "$expected" ]] || { [[ -n $pattern ]] && ! grep -Eq "$pattern" "$work/out"; }; then
        printf 'FAIL expected status %s and pattern %s: %s\n' "$expected" "$pattern" "$*" >&2
        cat "$work/out" >&2
        exit 1
    fi
    printf 'PASS status=%s %s\n' "$status" "$*"
}

for dir in system services logs backup maintenance; do
    for file in "$s/$dir/"*.sh; do
        check 0 'Usage:' bash "$file" --help
    done
done
check 0 'Timestamp:' bash "$s/system/system-info.sh"
check 0 'PID.*USER.*STAT' bash "$s/system/process-monitor.sh" 3
# Real utilization can be above either threshold. The report must contain samples.
for monitor in cpu memory disk; do
    status=0
    bash "$s/system/$monitor-monitor.sh" > "$work/out" || status=$?
    (( status <= 2 ))
    grep -Eq '[0-9]+%' "$work/out"
    echo "PASS live $monitor metrics"
done
check 0 'Default IPv4 and IPv6 routes' bash "$s/system/network-monitor.sh"
check 3 'integer thresholds' bash "$s/system/memory-monitor.sh" wrong 90
check 3 'Warning threshold' bash "$s/system/disk-monitor.sh" 90 80
check 3 'SECONDS' bash "$s/system/cpu-monitor.sh" 80 90 0
check 3 'TOP_N' bash "$s/system/process-monitor.sh" 0
check 3 'TCP port' bash "$root/tests/test-network-connectivity.sh" --tcp localhost 65536
check 3 'Missing command: uname' env PATH="$work/empty" /bin/bash "$s/system/system-info.sh"
check 3 'Missing command: ip' env PATH="$work/empty" /bin/bash "$s/system/network-monitor.sh"

mkdir "$work/bin"
cat > "$work/bin/df" <<'MOCK'
#!/usr/bin/env bash
if [[ ${MOCK_EMPTY_DISK:-} == 1 ]]; then exit 0; fi
printf '%s\n' 'Filesystem 1K-blocks Used Avail Use% Inodes IUsed IFree IUse% Mounted on'
printf '%s\n' 'source with spaces 100 30 70 30% 100 83 17 83% /data with spaces'
MOCK
cat > "$work/bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
if [[ ${MOCK_SERVICE_EMPTY:-} == 1 ]]; then exit 0; fi
unit=${*: -1}
state=active
if [[ "$unit" == "${MOCK_INACTIVE_UNIT:-unknown}" ]]; then state=inactive; fi
printf 'LoadState=loaded\nSubState=running\nActiveState=%s\n' "$state"
MOCK
cat > "$work/bin/journalctl" <<'MOCK'
#!/usr/bin/env bash
if [[ ${MOCK_JOURNAL_DENIED:-} == 1 ]]; then
    echo 'Permission denied' >&2
    exit 1
fi
if [[ ${MOCK_JOURNAL_EMPTY:-} == 1 ]]; then exit 0; fi
printf '%s\n' 'sshd: Failed password' 'systemd: Failed with result exit-code'
MOCK
chmod +x "$work"/bin/*
mock_path="$work/bin:$PATH"
check 1 '/data with spaces' env PATH="$mock_path" bash "$s/system/disk-monitor.sh" 80 90
check 2 '83%' env PATH="$mock_path" bash "$s/system/disk-monitor.sh" 50 80
check 3 'No disk usage' env PATH="$mock_path" bash "$s/system/disk-monitor.sh" 80 90 '^/data'
check 3 'No disk usage' env PATH="$mock_path" MOCK_EMPTY_DISK=1 bash "$s/system/disk-monitor.sh"
check 0 'linuxops heartbeat' bash "$s/services/lab-heartbeat.sh" --once
check 3 'Missing state' env PATH="$mock_path" MOCK_SERVICE_EMPTY=1 bash "$s/services/service-status.sh" ssh.socket
check 0 'ssh.service' env PATH="$mock_path" MOCK_INACTIVE_UNIT=ssh.socket bash "$s/services/service-health-check.sh"
check 2 'ActiveState=inactive' env PATH="$mock_path" MOCK_INACTIVE_UNIT=linuxops-heartbeat.service bash "$s/services/service-health-check.sh"
check 2 'Overall status: CRITICAL' env PATH="$mock_path" bash "$s/system/system-health.sh" 1 2
check 0 'Failed with result' env PATH="$mock_path" bash "$s/logs/log-analyzer.sh" failed-services
check 0 'No matching entries' env PATH="$mock_path" MOCK_JOURNAL_EMPTY=1 bash "$s/logs/log-analyzer.sh" auth
check 3 'Permission denied' env PATH="$mock_path" MOCK_JOURNAL_DENIED=1 bash "$s/logs/log-analyzer.sh" auth
check 0 'Matching journal lines: 1' env PATH="$mock_path" bash "$s/logs/failed-login-check.sh"
check 3 'missing or unreadable' bash "$s/logs/failed-login-check.sh" --file "$work/missing"
if (( EUID != 0 )); then
    touch "$work/auth.log"
    chmod 000 "$work/auth.log"
    check 3 'missing or unreadable' bash "$s/logs/failed-login-check.sh" --file "$work/auth.log"
else
    echo 'SKIP unreadable-file test needs a non-root account'
fi

check 0 'Package audit' bash "$s/maintenance/package-audit.sh" bash
check 3 'Invalid package name' bash "$s/maintenance/package-audit.sh" --invalid
check 0 'Cached upgrade candidates: [0-9]+' bash "$s/maintenance/patch-status.sh"
check 3 'See --help' bash "$s/maintenance/patch-status.sh" --apply
check 3 'missing or unreadable' bash "$s/maintenance/cleanup.sh" "$work/no-config" "$work/state"
check 2 '' bash "$s/maintenance/scheduled-job.sh" "$work/task.log" "$work/lock" /usr/bin/bash -c 'exit 2'
grep -F 'END exit=2' "$work/task.log"
echo 'PASS system and maintenance scripts'
