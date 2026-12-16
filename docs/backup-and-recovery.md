# Backup and recover lab data

Run as the lab account that can read the source and write the backup and recovery directories. Use a private, local Linux filesystem and a separate backup directory for each source. Quiesce writers or take a consistent filesystem snapshot of live data first. This file backup does not cross mount boundaries.

~~~bash
mkdir -m 0700 -p "$HOME/linuxops-backups" "$HOME/linuxops-recovery"
bash scripts/backup/backup.sh /srv/linuxops/app "$HOME/linuxops-backups" 7
ls -1 "$HOME/linuxops-backups"
read -r -p 'Path of a backup bundle to verify: ' bundle
(cd "$bundle" && sha256sum --check --strict files.sha256)
bash scripts/backup/restore.sh "$bundle" "$HOME/linuxops-recovery/app-restored"
find "$HOME/linuxops-recovery/app-restored" -maxdepth 2 -ls
~~~

A backup is published only after tar and SHA-256 checks. The exclusive backup lock serializes writes and retention. Keep the newest N complete timestamped bundles in that dedicated directory. Copy important bundles to independent storage and test recovery from the copy. A same-disk copy will be lost if that disk fails.

Restore copies the archive, verifies its digest, extracts to a private staging directory, compares regular file bytes to the archive, and publishes to a new path. Ownership is assigned by the restore account and filesystem. Modes and supported ACLs and extended attributes are restored. Inspect permissions before application cutover. Only use archives you trust. The sidecar detects corruption and provides no authentication against a person who can change both files.

Backup messages include timestamped start, publication, retention, and failure details. Cron captures this output in the project log. To test the failure and recovery path, see the [backup incident drill](../incidents/backup-restore-failure.md).
