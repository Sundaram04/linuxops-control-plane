#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=SCRIPTDIR/../scripts/lib/common.sh
source "${BASH_SOURCE[0]%/*}/../scripts/lib/common.sh"
usage() {
    echo 'Usage: test-network-connectivity.sh [--interface IFACE] [--gateway HOST] [--dns NAME] [--tcp HOST PORT]...'
    echo 'Defaults: DNS example.com; requires an active interface and an IPv4 or IPv6 default route.'
}
interface=''
gateway=''
dns=example.com
hosts=()
ports=()
operand() { [[ -n ${1:-} && $1 != -* ]] || die 'Expected an option value'; }
while (( $# )); do
    case $1 in
        --help) usage; exit 0 ;;
        --interface) operand "${2:-}"; interface=$2; shift 2 ;;
        --gateway) operand "${2:-}"; gateway=$2; shift 2 ;;
        --dns) operand "${2:-}"; dns=$2; shift 2 ;;
        --tcp)
            operand "${2:-}"
            if [[ ! ${3:-} =~ ^[1-9][0-9]{0,4}$ ]] || (( $3 > 65535 )); then
                die 'TCP port must be 1-65535'
            fi
            hosts+=("$2"); ports+=("$3"); shift 3 ;;
        *) die "Unknown option: $1" ;;
    esac
done
require ip getent timeout
if [[ -n $gateway ]]; then require ping; fi
if (( ${#hosts[@]} > 0 )); then require nc; fi
failed=0
fail() { printf 'FAIL %s\n' "$*" >&2; failed=2; }
ok() { printf 'OK %s\n' "$*"; }
args=(up)
[[ -z $interface ]] || args+=(dev "$interface")
links=$(ip -br link show "${args[@]}") || die "Cannot inspect interface ${interface:-list}"
# The explicitly selected interface may be loopback for isolated tests.
if [[ -z $links ]]; then
    fail "interface ${interface:-list} is down or empty"
elif [[ -z $interface && $links == lo[[:space:]]* && $links != *$'\n'* ]]; then
    fail 'only the loopback interface is up'
else
    ok "interfaces administratively up: $links"
fi
route4=$(ip -4 route show default) || die 'Cannot read IPv4 routes'
route6=$(ip -6 route show default) || die 'Cannot read IPv6 routes'
if [[ -n $route4 || -n $route6 ]]; then
    ok "default route: ${route4:-$route6}"
else
    fail 'no default route'
fi
if [[ -n $gateway ]]; then
    if ping -n -c 1 -W 2 -- "$gateway" >/dev/null 2>&1; then
        ok "gateway replied: $gateway"
    else
        fail "gateway had no ICMP reply: $gateway"
    fi
fi
if resolved=$(timeout 6s getent ahosts "$dns") && [[ -n $resolved ]]; then
    ok "name resolution: $dns -> ${resolved%%[[:space:]]*}"
else
    fail "cannot resolve $dns through the configured name service"
fi
for index in "${!hosts[@]}"; do
    endpoint=${hosts[index]}
    port=${ports[index]}
    if timeout 6s nc -z -w 3 -- "$endpoint" "$port"; then
        ok "TCP $endpoint $port"
    else
        fail "TCP $endpoint $port unreachable; inspect address, route, firewall, and listener"
    fi
done
exit "$failed"
