# Patch a lab guest

Choose one lab VM and take a VirtualBox snapshot with the workload quiesced. Inspect package sources and current versions, and identify pending updates before changing packages.

~~~bash
apt-cache policy
sudo apt update
bash scripts/maintenance/package-audit.sh openssh-server bash
bash scripts/maintenance/patch-status.sh
apt-get -s upgrade
~~~

The status script reads cached APT metadata through Ubuntu's python3-apt package. Refresh with sudo apt update before making decisions. The security label reflects the selected candidate's trusted `<codename>-security` origin (detected from `/etc/os-release`) and can miss superseded versions or packages from other update channels. The reboot marker is supplied by packages and should be reviewed alongside kernel and service state.

Run the controlled upgrade from a VM console or with console access available. The script refreshes metadata, previews a no-removals upgrade, asks for PATCH, and lets APT display its confirmation. sudo is used for APT when the operator is not root.

~~~bash
mkdir -m 0700 -p "$HOME/linuxops-patch-records"
bash scripts/maintenance/patch-status.sh --apply "$HOME/linuxops-patch-records/patch.log"
tail -n 4 "$HOME/linuxops-patch-records/patch.log"
dpkg --audit
tail -n 30 /var/log/apt/history.log
bash scripts/maintenance/patch-status.sh
systemctl --failed
~~~

Review the exit status, patch record, and APT and dpkg logs. If a reboot is required, schedule it and retest reachability, SSH, and the heartbeat. Rollback typically means restoring the reviewed VM snapshot and recovering data changed since it was taken. Package downgrades are dependency-sensitive.

For disposable package practice, check dpkg -l tree. If tree was absent before the exercise, try sudo apt install tree, apt-cache policy tree, apt remove --simulate tree, and sudo apt remove tree. Review sudo apt purge tree if you intend to remove its configuration. Preview apt autoremove --simulate and inspect every package before deciding whether to run the real command. Avoid these exercises on a guest with an active change or critical workload.
