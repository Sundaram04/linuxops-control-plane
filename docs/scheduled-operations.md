# Schedule app guest operations

Deploy the scripts using the [operations runbook](operations-runbook.md) and provision [appuser and its lab data directory](user-management.md) first. Install cron only on a guest where the account and backup source exist. The example uses /etc/cron.d syntax with a username field. Run these steps from the checkout on the app guest.

~~~bash
sudo install -d -o root -g root -m 0755 /etc/linuxops
sudo install -d -o appuser -g appuser -m 0750 /var/log/linuxops /var/lib/linuxops
sudo install -d -o appuser -g appuser -m 0700 /var/lib/linuxops/run /var/lib/linuxops/backups
sudo install -o root -g root -m 0644 automation/logrotate/linuxops.conf /etc/linuxops/logrotate.conf
sudo -u appuser /usr/bin/bash /opt/linuxops-control-plane/scripts/maintenance/cleanup.sh \
  /etc/linuxops/logrotate.conf /var/lib/linuxops/run/logrotate.status --dry-run
sudo -u appuser /usr/bin/bash /opt/linuxops-control-plane/scripts/maintenance/scheduled-job.sh \
  /var/log/linuxops/disk.log /var/lib/linuxops/run/cron.lock \
  /usr/bin/bash /opt/linuxops-control-plane/scripts/system/disk-monitor.sh 80 95 '' /
sudo install -o root -g root -m 0644 automation/cron/scheduled-jobs.example /etc/cron.d/linuxops
sudo systemctl enable --now cron.service
sudo journalctl -u cron.service --since today
sudo tail -n 10 /var/log/linuxops/health.log
~~~

Look for START and END lines with timestamps and exit codes. A held lock writes SKIP and returns 75. The next scheduled invocation can proceed when the lock is released. The logrotate state and configuration are dedicated to the job and do not touch the distribution's rotation state. Read prior compressed logs using zcat. To disable these jobs, remove /etc/cron.d/linuxops after confirming the path and leave the distro cron daemon running.
