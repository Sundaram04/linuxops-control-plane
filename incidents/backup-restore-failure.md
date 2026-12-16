# Rejected restore after archive corruption

Run the isolated backup test as an ordinary lab user.

~~~bash
bash tests/test-backup-restore.sh
~~~

The test creates a good archive, restores it, and then appends bytes to the test archive. The digest mismatch produces an error and leaves the proposed restore target absent. Investigate with sha256sum --check --strict files.sha256 from inside the affected bundle. For an actual recovery, select a known-good independent backup and preserve the damaged copy for investigation.

The test backs up the changed sample data again, verifies retention, then restores and compares the new contents. Record the checksum error and successful recovery. Prevent silent loss by validating every archive, keeping independent copies, and rehearsing restores.
