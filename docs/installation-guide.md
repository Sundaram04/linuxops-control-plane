# Configure each Ubuntu guest

Create the VMs using the [VirtualBox setup guide](../infrastructure/virtualbox/setup-guide.md). Run the following through each VM console. sudo provides access to system packages and configuration.

~~~bash
hostnamectl
sudo timedatectl set-timezone UTC
sudo timedatectl set-ntp true
timedatectl status
timedatectl timesync-status
date -Is
apt-cache policy
cat /etc/apt/sources.list.d/ubuntu.sources
sudo apt update
sudo apt install openssh-server ufw logrotate cron acl curl wget git nano htop tree jq \
  dnsutils iproute2 iputils-ping netcat-openbsd lsof ncdu rsync unzip zip traceroute \
  tcpdump sysstat shellcheck python3-apt
dpkg-query -W openssh-server ufw logrotate cron acl iproute2 dnsutils shellcheck
~~~

Verify the package sources point to trusted Ubuntu release repositories with the active `<codename>-security` suite (for example, `resolute-security` on Ubuntu 26.04.1 LTS). The default archive and mirror can vary. If NTP is still synchronizing, inspect systemctl status systemd-timesyncd and the outbound NAT path. Record versions and UTC synchronization from each guest.

To resolve lab peer hostnames over the host-only network without local DNS, add the verified private addresses to `/etc/hosts` on each installed guest (omitting any unprovisioned host):

~~~text
192.168.56.10 linuxops-control
192.168.56.11 linuxops-app01
192.168.56.12 linuxops-worker01
~~~

## SSH and firewall

1. Inspect the active units with systemctl status ssh.socket ssh.service and listening sockets with sudo ss -ltnp. Use sudo systemctl enable --now ssh.socket on the Ubuntu socket-activation setup if the socket is disabled. If the guest uses a deliberately configured standalone SSH service, enable ssh.service instead.
2. On the Windows host generate a dedicated Ed25519 key with ssh-keygen -t ed25519 -f "$env:USERPROFILE/.ssh/linuxops_lab" and set a passphrase. Keys stay in the host credential directory. Install only the public key via the VM console in the administrator's ~/.ssh/authorized_keys with directory mode 0700 and file mode 0600. Before accepting the first connection, compare the SSH host-key fingerprint to the VM console output of sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub.
3. From the Windows host test ssh -i "$env:USERPROFILE/.ssh/linuxops_lab" -o IdentitiesOnly=yes -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no opsadmin@192.168.56.10 and verify sudo -l. Repeat for .11 and .12. For control-to-peer access create a dedicated key on the control guest and install its public key on the peers using the same procedure.
4. Keep a live console and authenticated SSH session. Inspect sudo ufw status numbered, then replace enp0s8 below with the confirmed private interface. Inspect existing rules and remove any broad SSH entries after verifying the subnet-specific rule. TCP 22 is the only lab inbound allowance.

~~~bash
sudo ufw allow in on enp0s8 from 192.168.56.0/24 to any port 22 proto tcp comment 'LinuxOps management'
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw enable
sudo ufw status numbered
~~~

5. Confirm a fresh key login after enabling UFW. Then install the [SSH example](../infrastructure/configs/sshd-lab.conf.example) as root:root, mode 0644, at /etc/ssh/sshd_config.d/00-linuxops-lab.conf. Run sudo sshd -t and sudo sshd -T -C user=opsadmin,host=labhost,addr=192.168.56.1 | grep -E 'passwordauthentication|kbdinteractiveauthentication|permitrootlogin|pubkeyauthentication'. Resolve conflicts before reloading. Run sudo systemctl reload ssh.service while a verified session is active. Verify a new key login and effective SSH settings again.
6. If SSH fails, use the console to inspect sudo journalctl -u ssh.service -u ssh.socket -b, sudo ss -ltnp, and sudo ufw status numbered. Remove or correct only the new config/rule and recheck from the console. Deleting a UFW rule uses sudo ufw delete RULE_NUMBER after re-reading the numbered list.

[Ubuntu OpenSSH documentation](https://documentation.ubuntu.com/server/how-to/security/openssh-server/) · [Ubuntu 24.04 socket activation notes](https://documentation.ubuntu.com/release-notes/24.04/) · [Ubuntu firewall documentation](https://documentation.ubuntu.com/server/how-to/security/firewalls/)
