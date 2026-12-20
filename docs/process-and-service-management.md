# Inspect processes and manage services

~~~bash
ps -eo pid,ppid,user,stat,%cpu,%mem,comm --sort=-%cpu | head
top -b -n 1
htop
uptime
free -h
nice -n 10 sleep 120 & demo_pid=$!
ps -p "$demo_pid" -o pid,ni,user,stat,comm
pgrep -a -x sleep
pidof sleep
renice -n 15 -p "$demo_pid"
kill -TERM "$demo_pid"
wait "$demo_pid"
~~~

ps %CPU is a lifetime process average. The CPU monitor samples the host over an interval. Use pkill only with a narrow selector verified with pgrep first. For example, start bash -c 'exec -a linuxops-demo-sleep sleep 120' in the background, confirm its full command line with pgrep -af '^linuxops-demo-sleep 120$', then stop it with pkill -TERM -u "$(id -u)" -f '^linuxops-demo-sleep 120$'.

## Install the sample unit

Use the deployment procedure in the [runbook](operations-runbook.md) to install scripts under /opt/linuxops-control-plane. Install the units from the checkout using sudo for root-owned system configuration.

~~~bash
sudo install -m 0644 automation/systemd/linuxops-heartbeat.service /etc/systemd/system/
sudo install -m 0644 automation/systemd/system-health.service /etc/systemd/system/
sudo systemd-analyze verify /etc/systemd/system/linuxops-heartbeat.service /etc/systemd/system/system-health.service
sudo systemctl daemon-reload
sudo systemctl enable --now linuxops-heartbeat.service
systemctl status linuxops-heartbeat.service
journalctl -u linuxops-heartbeat.service -n 15 --no-pager
bash scripts/services/service-health-check.sh
sudo systemctl start system-health.service
journalctl -u system-health.service -n 100 --no-pager
~~~

DynamicUser assigns a restricted system identity. ProtectHome and ProtectSystem limit access, and the heartbeat writes only to the journal. system-health.service is on-demand and reflects the report's nonzero status in systemctl. On SSH-only machines, install the heartbeat before expecting the default full report to be healthy. The heartbeat has no application reload handler. Use daemon-reload after editing unit files and restart to apply them. For a unit that implements reload, verify systemctl show -p CanReload UNIT then run sudo systemctl reload UNIT.

Stop, start, restart, disable, and re-enable the sample with sudo systemctl stop, start, restart, disable, and enable. Inspect systemctl show -p LoadState -p ActiveState -p SubState linuxops-heartbeat.service before and after operations. If the start limit is reached, correct the underlying problem, then run sudo systemctl reset-failed linuxops-heartbeat.service before restarting. See the [failure drill](../incidents/service-failure.md).
