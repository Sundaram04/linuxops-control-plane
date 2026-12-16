# Linux commands used in the lab

| Task | Commands | What to verify |
| --- | --- | --- |
| Host identity and clock | hostnamectl · date -Is · timedatectl status | Expected hostname, UTC, and synchronized system clock |
| Identity and privilege | id · getent passwd appuser · getent group monitoring · sudo -l | Account IDs, group membership, and effective operator privileges |
| Permissions | stat -c '%A %U:%G %n' PATH · namei -l PATH · getfacl PATH | Path traversal, file owner, group mode, ACL and mask |
| Resource triage | uptime · free -h · df -h · df -i · du -xhd1 PATH | Load, available memory, block space and inode constraints |
| Processes | ps -ef · top · pgrep -a -x NAME · kill -TERM PID | Verify the exact target before sending a signal |
| Units and logs | systemctl --failed · systemctl status UNIT · journalctl -u UNIT -b | Unit state and timestamped log context |
| Connectivity | ip -br addr · ip route get IP · ip neigh · ss -lntu · dig NAME | Address, path, neighbor reachability, local listening sockets, and resolver answer |
| Package state | apt-cache policy PACKAGE · dpkg-query -W PACKAGE · dpkg --audit | Installed and candidate versions and package database integrity |
| Archive verification | sha256sum --check --strict files.sha256 · tar -tzf files.tar.gz | Sidecar digest matches and archive listing is readable |

Follow the [operations runbook](operations-runbook.md) for procedures and the module guides for expected results.
