# LinuxOps Phase 1 operations runbook

## Provision and deploy

1. Build and secure the three guests in the [installation guide](installation-guide.md). Verify the private routes, hostnames, and key access before setting up services.
2. As the VM operator clone the project with git clone --branch phase-1/linux-foundation https://github.com/Sundaram04/linuxops-control-plane.git. From the checkout review git log --oneline and follow the [test report](phase-1-test-report.md).
3. Deploy reviewed script files under /opt. Root owns the runtime copy so service accounts can read it without altering executable content. Re-run this command after reviewing and pulling a known-good change.

~~~bash
sudo install -d -o root -g root -m 0755 /opt/linuxops-control-plane
sudo rsync -r --chown=root:root --chmod=D755,F755 scripts/ /opt/linuxops-control-plane/scripts/
~~~

4. Install the [heartbeat and on-demand report](process-and-service-management.md) on each guest where you want the default combined report. Configure [restricted users](user-management.md) where appropriate and install [app scheduling](scheduled-operations.md) on linuxops-app01.
5. Record guest hostname, Ubuntu version, private address, route, and results. From each VM run the [private-network test](networking-guide.md) against its two peers. Verify key login in both directions where keys have been explicitly enrolled. Keep SSH on the private network.

## Daily triage

~~~bash
bash scripts/system/system-health.sh 80 95
systemctl --failed
journalctl -b -p err --since today --no-pager
bash scripts/logs/log-analyzer.sh failed-services today
df -h /
df -i /
ip -br addr
ss -lntu
~~~

A report exit of 1 means at least one warning threshold, 2 means a critical threshold or service state, and 3 means an input or collection failure. Investigate collection failures before relying on the report. For disk pressure identify the affected mount with df and use du -xhd1 on that mount. For lost connectivity start with routes and DNS, then compare the destination's UFW rules and listeners.

## Basic security review

~~~bash
sudo ufw status verbose
sudo ufw status numbered
sudo sshd -t
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication|kbdinteractiveauthentication'
sudo -l
sudo find /srv/linuxops /opt/linuxops-control-plane -xdev -type f -perm -0002 -print
sudo find /srv/linuxops /opt/linuxops-control-plane -xdev ! -type l -printf '%m %u:%g %p\n'
systemctl list-units --type=service --state=running
systemctl list-unit-files --state=enabled
sudo ss -lntup
~~~

Expect only the allowed TCP 22 path from the private interface and subnet. A wildcard listener can be normal for socket-activated SSH, so reconcile it with UFW and ensure VirtualBox NAT port forwarding is empty. Review unexpected write access, group membership, and services before altering permissions or stopping anything. Confirm a fresh login after changing SSH or UFW and keep the VM console open during the change.

## Maintenance and incident recovery

| Trigger | Procedure |
| --- | --- |
| Pending security updates | [Preview, patch interactively, verify, and log](patch-management.md) |
| Scheduled job failure or lock contention | Inspect job's END or SKIP lines, then [check cron](scheduled-operations.md) |
| Data loss or corrupt backup | [Verify checksum and recover to a separate target](backup-and-recovery.md) |
| Unexpected service stop | [Inspect the journal, resolve the cause, then restart](../incidents/service-failure.md) |
| High utilization or DNS symptoms | Use the targeted [incident drills](../incidents/) and capture timestamps |

Before closing an incident record the affected VM, start time, symptom, working hypothesis, confirmed cause, corrective command, verification output, and prevention. Redact secrets, login identifiers, and irrelevant machine details before publishing.
