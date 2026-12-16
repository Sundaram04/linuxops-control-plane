# LinuxOps Control Plane

A three-server lab for practicing Linux infrastructure operations. Phase 1 covers provisioning, least-privilege administration, Bash diagnostics, systemd, cron, patching, and file recovery. The implementation is on the [Phase 1 branch](https://github.com/Sundaram04/linuxops-control-plane/tree/phase-1/linux-foundation). WSL and container validation are recorded in the [test report](docs/phase-1-test-report.md). Three-VM acceptance is pending.

## Lab topology

| Ubuntu Server 24.04 LTS VM | Role | Proposed private IPv4 |
| --- | --- | --- |
| linuxops-control | Administration and peer checks | 192.168.56.10 |
| linuxops-app01 | Sample service and backup exercises | 192.168.56.11 |
| linuxops-worker01 | Secondary managed workload | 192.168.56.12 |

The lab design gives each VM a VirtualBox host-only interface on the proposed 192.168.56.0/24 subnet and its own NAT adapter for outbound access. Use a different private subnet if the host has an overlapping route. SSH uses keys and a private-interface UFW rule. The heartbeat uses the system journal and requires no inbound socket. [Architecture](docs/architecture.md) · [Network design](infrastructure/virtualbox/network-design.md)

## Install and operate

Follow the [VirtualBox setup](infrastructure/virtualbox/setup-guide.md), [Ubuntu installation guide](docs/installation-guide.md), and [operations runbook](docs/operations-runbook.md). Use a Bash shell from the Phase 1 checkout on Ubuntu.

~~~bash
bash scripts/system/system-info.sh
bash scripts/system/system-health.sh 80 95
bash scripts/system/process-monitor.sh 8
bash scripts/logs/log-analyzer.sh failed-services today
bash scripts/maintenance/patch-status.sh
~~~

The health report returns 0 for healthy, 1 for warning, 2 for critical, and 3 when a check could not run. The default service check expects SSH and the installed heartbeat. Individual scripts accept --help. See [backup and recovery](docs/backup-and-recovery.md) and [scheduled operations](docs/scheduled-operations.md) for examples that write data.

## Run checks and incident drills

~~~bash
while IFS= read -r -d '' file; do
    bash -n "$file" || exit 1
done < <(find scripts tests -name '*.sh' -print0)
find scripts tests -name '*.sh' -exec shellcheck -x {} +
bash tests/test-system-scripts.sh
bash tests/test-backup-restore.sh
bash tests/test-network-connectivity.sh --dns localhost
~~~

Run the test suite as a non-root lab user with the packages in the installation guide. The connectivity check expects a default route. See the [networking guide](docs/networking-guide.md) to test both peers from every VM. Practice [high CPU](incidents/high-cpu.md), [disk pressure](incidents/disk-space-exhaustion.md), [service failure](incidents/service-failure.md), [DNS lookup failure](incidents/dns-resolution-failure.md), and [archive corruption](incidents/backup-restore-failure.md).

## Repository map

| Directory | Contents |
| --- | --- |
| infrastructure/ | VirtualBox setup, network and SSH templates, and lab inventory |
| scripts/ | System, service, logging, backup, and maintenance tools |
| automation/ | systemd units, cron example, and project log rotation |
| docs/ and incidents/ | Operational procedures, test evidence, and incident drills |
| tests/ | Script, recovery, and network validation |

## Limitations and screenshots

This foundation provides per-machine CLI diagnostics. Backups are file-based, and update candidates depend on locally cached APT metadata. Keep private keys, credentials, generated logs, VM images, and archives outside Git. The screenshot and sanitized terminal evidence checklist is in the [test report](docs/phase-1-test-report.md).

## Roadmap

1. Linux infrastructure foundation and three-VM acceptance.
2. Linux agent and automation engine.
3. Monitoring and observability.
4. Control plane and incident management.
5. Reliability, security, and AWS deployment.
