# Disk utilization threshold

Detect a capacity warning without filling a filesystem. Select a lab directory on a filesystem with free space and use a low temporary threshold.

~~~bash
scratch=$(mktemp -d -p "$HOME")
dd if=/dev/zero of="$scratch/linuxops-drill.bin" bs=1M count=8 status=none
bash scripts/system/disk-monitor.sh 0 100 '' "$scratch"
du -ah "$scratch" | sort -h | tail
df -h "$scratch"
df -i "$scratch"
unlink "$scratch/linuxops-drill.bin"
rmdir "$scratch"
bash scripts/system/disk-monitor.sh 80 95 '' "$HOME"
~~~

A status of 1 indicates the temporary threshold was crossed. The expected cause is the deliberately low threshold; the 8 MiB test file provides a bounded example for du. Verify capacity and inode use at the normal thresholds after removing only the test file. Record the measured percentages. Prevent recurrence by tracking sustained growth and inode usage and retaining bounded archives.
