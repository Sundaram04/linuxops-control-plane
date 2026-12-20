# Heartbeat service interruption

On a configured lab guest, confirm the heartbeat is active and record a timestamp. Deliberately stop only the sample service and observe the health check return 2.

~~~bash
date -Is
systemctl status linuxops-heartbeat.service
sudo systemctl stop linuxops-heartbeat.service
bash scripts/services/service-status.sh linuxops-heartbeat.service
sudo journalctl -u linuxops-heartbeat.service --since '10 minutes ago' --no-pager
sudo systemctl restart linuxops-heartbeat.service
systemctl is-active linuxops-heartbeat.service
sudo journalctl -u linuxops-heartbeat.service -n 10 --no-pager
~~~

The stop event and preceding heartbeat identify a controlled operator stop. To capture a genuine failure without changing the installed unit, run sudo systemd-run --unit=linuxops-drill-failure --wait /usr/bin/false. The command exits nonzero. Then inspect sudo journalctl -u linuxops-drill-failure.service -b --no-pager and the failed-services mode of the log analyzer. Record the failure timestamp and process exit status. Clear the failed transient unit with sudo systemctl reset-failed linuxops-drill-failure.service if it remains loaded.

Verify fresh heartbeat output and health after recovery. For recurring failures inspect journal history and unit configuration before restarting. The unit's restart policy applies to unexpected failures.
