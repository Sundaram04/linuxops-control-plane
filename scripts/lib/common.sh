#!/usr/bin/env bash
# Shared CLI contract: 0 OK, 1 warning, 2 critical, 3 unavailable or invalid input.
die() { printf 'ERROR: %s\n' "$*" >&2; exit 3; }

require() {
    local command_name
    for command_name; do
        command -v "$command_name" >/dev/null || die "Missing command: $command_name"
    done
}

# The integer bounds also keep Bash arithmetic within a predictable range.
limits() {
    warning=${1:-80}
    critical=${2:-95}
    if [[ ! $warning =~ ^(0|[1-9][0-9]?|100)$ || ! $critical =~ ^(0|[1-9][0-9]?|100)$ ]]; then
        die 'Expected integer thresholds between 0 and 100'
    fi
    (( warning < critical )) || die 'Warning threshold must be below critical'
}

severity() {
    local value=$1
    if (( value >= critical )); then return 2; fi
    if (( value >= warning )); then return 1; fi
    return 0
}

readout() {
    "$@" || die "Command failed: $1"
}
