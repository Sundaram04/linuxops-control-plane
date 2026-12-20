# Phase 1 implementation and validation

The repository implementation was exercised on 17 December 2026 (India Standard Time). The test systems were Ubuntu 24.04.4 LTS under WSL2 with systemd and a disposable Ubuntu 24.04 container. The Windows project volume had about 22.5 GiB free and VirtualBox was absent from PATH and its standard installation location. The three VirtualBox guests and their private network remain blocked pending host preparation and guest installation. [VM specifications](../infrastructure/virtualbox/vm-specifications.md)

## Executed checks

| Check | Expected result | Observed result | Status |
| --- | --- | --- | --- |
| Bash syntax and ShellCheck | All 22 project Bash files parse and lint | Bash syntax and ShellCheck 0.9.0 returned success | PASS |
| Monitoring and maintenance suite | Live metrics and correct handling of bad inputs, dependencies, files, permissions and empty results | Suite passed as nobody on Ubuntu 24.04. Disk fixtures produced warning and critical exits and tested a mount path with spaces | PASS |
| Backup and restore suite | Recover data, modes and links, reject existing destination and corrupted archive, enforce retention | Round-trip passed as nobody. Digest mismatch returned an error and left the restore target absent | PASS |
| Identity and directory permissions | Restricted user writes its workload file and cannot write the protected directory | Verified application user, setgid directory, monitoring ACL, and creation, modification and deletion of a practice account in the Ubuntu container | PASS |
| Controlled package update | Install approved upgrades and record status | Six packages upgraded in the Ubuntu container, patch log recorded SUCCEEDED, cached candidates dropped to zero, and dpkg --audit printed nothing | PASS |
| Cron and project log rotation | Job runs as appuser, lock prevents overlap, and rotation targets project logs | Real cron tick with the disk job temporarily scheduled every minute wrote END exit=0 as appuser. The contention test returned 75 and the rotation fixture produced a rotated file | PASS |
| Service health and journal | Unit starts, stop is detected, recovery succeeds, and deliberately failed service appears in logs | systemd-analyze verified the unit files. A temporary WSL unit with the heartbeat's sandbox settings ran, was detected as down after stopping, and recovered. The failure unit produced status=1/FAILURE | PASS |
| Key-based SSH and endpoint diagnostics | Connection succeeds via the expected key with password authentication disabled | A disposable loopback-only SSH server accepted the key with StrictHostKeyChecking enabled. Interface, route, gateway, and TCP probes succeeded | PASS |
| High CPU drill | Identify bounded busy loop and verify it exits | Container process monitor showed the busy loop at about 100% of one logical CPU. It disappeared after stopping the timeout wrapper | PASS |
| Disk drill | Configurable warning, bounded file, normal check after cleanup | An 8 MiB file triggered the intentionally low threshold check. The normal-threshold check passed after file removal | PASS |
| DNS drill | Negative test name fails, known-good name resolves | Reserved .invalid returned NXDOMAIN and exit 2. The example.com query recovered with NOERROR and exit 0 | PASS |

The container exercised real commands in an isolated network namespace with its own filesystem and package database. Resource counters there can describe its underlying Linux kernel. The WSL service check used a transient equivalent of the deployed heartbeat unit. The Phase 1 branch stays open for acceptance on the specified VM topology.

## Three-VM acceptance

### Host-side & `linuxops-control` live VM validation (20 December 2026)

- **WSL2 (Ubuntu 24.04.4 LTS):** Re-ran `bash -n` on all 22 project `.sh` files, `tests/test-system-scripts.sh`, `tests/test-backup-restore.sh`, `tests/test-network-connectivity.sh --dns localhost`, and a unit check of `patch-status.sh` codename detection (`noble-security` and `resolute-security`) — all **PASS** in WSL2 (`shellcheck` not installed in WSL2).
- **`linuxops-control` (VirtualBox VM `9227d018-bf99-4742-b477-614f90e7be6e`, real guest via key-based SSH):**
  - **OS & kernel:** `Ubuntu 26.04.1 LTS (Resolute Raccoon)`, `VERSION_CODENAME=resolute`, `Linux 7.0.0-48-generic x86_64`, hostname `linuxops-control`.
  - **Network & DNS:** `enp0s3` (`08:00:27:de:71:80`, NAT `10.0.2.15/24`, default route via `10.0.2.2`, DNS `192.168.1.1`); `enp0s8` (`08:00:27:5a:bb:2e`, Host-only `192.168.56.10/24`). `getent ahosts google.com` and `test-network-connectivity.sh --interface enp0s8 --dns example.com` **PASS**.
  - **Time & SSH:** `Etc/UTC`, `System clock synchronized: yes`, `NTP service: active`. `ssh.socket` and `ssh.service` active on `0.0.0.0:22` and `[::]:22`; Ed25519 key-based login from Windows `192.168.56.1` **PASS**.
  - **Diagnostics & test suites (non-root):** `bash -n` (22 scripts), `system-info.sh`, `cpu-monitor.sh` (10%, 2 CPUs), `memory-monitor.sh` (21%, 1.6 GiB), `disk-monitor.sh` (51% used, 20% inodes on `/`), `network-monitor.sh`, `process-monitor.sh`, `log-analyzer.sh failed-services today`, `failed-login-check.sh today` (`0` matching lines), `package-audit.sh openssh-server bash`, `patch-status.sh` (`46` cached candidates from `resolute-updates`), `tests/test-backup-restore.sh`, and `tests/test-system-scripts.sh` all **PASS** on `linuxops-control`.
  - **Pending `sudo` tasks on `linuxops-control`:** Installing remaining packages (`ufw`, `shellcheck`, `cron`, `logrotate`, `acl`, `dnsutils`, `iputils-ping`, etc.), configuring UFW (`192.168.56.0/24` on `enp0s8` port 22), hardening `sshd`, deploying `/opt/linuxops-control-plane`, and enabling `linuxops-heartbeat.service` (blocked only on interactive `sudo` password entry).

### Guest acceptance checklist

- [x] Install VirtualBox and register the three guests with dedicated local storage under `D:\VirtualBox VMs`. Follow the [VirtualBox setup guide](../infrastructure/virtualbox/setup-guide.md).
- [x] Record configured IPs, hostnames, UTC synchronization, and both routes on `linuxops-control`. (`linuxops-app01` and `linuxops-worker01` pending.)
- [ ] Validate TCP 22 and key-based SSH on the exact host-only subnet, all six directed peer connectivity checks, and UFW policy. Verify no NAT forwarding exists. **BLOCKED** until the guests are built.
- [ ] Validate role identities, ACLs, installed unit startup and recovery, actual cron schedules, and the package workflow on the VM roles. **NOT RUN** on guests.
- [ ] Repeat the five drills on the appropriate VM and record results for this topology. **NOT RUN** on guests.
- [ ] Review the Phase 1 branch and merge into main after VM acceptance.

## Terminal evidence to capture

Capture VirtualBox Manager showing the three guests, hostnamectl and ip -br address for each, a private key-only SSH session (hide filenames or data as needed), UFW status, the combined health report, journal recovery and cron END lines, and a successful checksum and restore. Screenshots from the three-VM lab are pending.
