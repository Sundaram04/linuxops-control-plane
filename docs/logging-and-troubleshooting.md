# Logs and troubleshooting

~~~bash
journalctl -b -p warning --no-pager
journalctl -u linuxops-heartbeat.service --since '2 hours ago' --no-pager
journalctl -k -b --no-pager
sudo dmesg --level=warn,err
bash scripts/logs/log-analyzer.sh errors today
bash scripts/logs/log-analyzer.sh failed-services '2 hours ago'
bash scripts/logs/log-analyzer.sh unit linuxops-heartbeat.service today
bash scripts/logs/failed-login-check.sh today
bash scripts/logs/failed-login-check.sh --auth-log
~~~

Use journalctl --list-boots to see retained boots. If journalctl reports restricted visibility, run the same command through an authorized sudo session or a member of systemd-journal. Ubuntu installations with rsyslog may also have /var/log/syslog, /var/log/auth.log, or /var/log/kern.log. Check that each file exists and is readable before running tail or grep. Use sudo only for access granted by the operator's role. dmesg can require privilege because the kernel log may contain sensitive data.

Failed-login counts describe matching SSH log lines in the selected, visible source. One login can produce several lines, configuration and rotation affect coverage, and a failed attempt can reflect an operator typo. Record timestamps and causes with sensitive fields redacted.

See the [service failure drill](../incidents/service-failure.md) and [operations runbook](operations-runbook.md) for diagnosis and project-only log rotation.
