# Lab account and directory administration

Use the installer-created operator (for example opsadmin) for administration. Confirm with id and sudo -l before making changes. getent passwd and getent group inspect NSS, which may include sources beyond /etc/passwd and /etc/group. /etc/shadow contains protected password and aging data. Use sudo passwd -S USER for status without displaying password hashes.

## Restricted workload ownership

Create appuser on linuxops-app01 and workeruser on linuxops-worker01. Run the application example below only on the app guest. Create only accounts missing from getent and review existing entries before reusing them.

~~~bash
sudo groupadd --system monitoring
sudo useradd --system --user-group --no-create-home --shell /usr/sbin/nologin appuser
sudo install -d -o root -g root -m 0755 /srv/linuxops
sudo install -d -o appuser -g appuser -m 2750 /srv/linuxops/app
sudo install -d -o root -g root -m 0700 /srv/linuxops/admin
sudo -u appuser /usr/bin/bash -c 'umask 027; printf "lab workload data\n" > /srv/linuxops/app/check.txt'
stat -c '%A %a %U:%G %n' /srv/linuxops/{app,admin} /srv/linuxops/app/check.txt
sudo -u appuser test -w /srv/linuxops/app/check.txt
sudo -u appuser test ! -w /srv/linuxops/admin
sudo -l -U appuser
~~~

The setgid directory bit inherits the owning appuser group on new files. Mode 2750 lets the owner write, the group traverse and read, and denies access to other users. The admin directory is root-only. On the worker guest repeat the restricted-account and application-directory steps with workeruser and /srv/linuxops/worker. These identities have no interactive shell or administrator privileges.

Allow an approved monitoring identity to read the example file with a group ACL while keeping ownership unchanged. Add only the approved identity to the monitoring group with sudo usermod -aG monitoring USER, then start a fresh login. Inspect and remove access with id USER and sudo gpasswd -d USER monitoring.

~~~bash
sudo setfacl -m g:monitoring:rx /srv/linuxops/app
sudo setfacl -m g:monitoring:r-- /srv/linuxops/app/check.txt
getfacl /srv/linuxops/app /srv/linuxops/app/check.txt
~~~

## Practice permissions and test-account lifecycle

Use a disposable account and path. Confirm the name is unused with getent passwd linuxops-practice, then run sudo useradd --create-home --shell /bin/bash linuxops-practice. To set a temporary test password use sudo passwd linuxops-practice interactively. Run sudo usermod --comment 'Temporary permissions practice' linuxops-practice. Use sudo passwd -l and sudo passwd -u on this account to lock and unlock its password. Inspect with sudo passwd -S linuxops-practice. Locking a password leaves other authentication methods available; to disable logins, also review SSH keys, sessions, and account expiry.

~~~bash
scratch=$(mktemp -d)
touch "$scratch/demo"
chmod u=rw,g=r,o= "$scratch/demo"
chmod 0640 "$scratch/demo"
sudo chown linuxops-practice "$scratch/demo"
sudo chgrp monitoring "$scratch/demo"
stat -c '%A %a %U:%G %n' "$scratch/demo"
mkdir "$scratch/shared"
chmod 1770 "$scratch/shared"
stat -c '%A %a %n' "$scratch/shared"
stat -c '%A %a %U:%G %n' /usr/bin/passwd
sudo unlink "$scratch/demo"
rmdir "$scratch/shared" "$scratch"
~~~

The sticky bit restricts deletion and renaming in a shared writable directory. Inspect setuid on the system passwd binary to see how a process gets the file owner's effective UID. Keep setuid away from ad hoc lab binaries.

Before removing the practice identity, inspect pgrep -a -u linuxops-practice, getent passwd linuxops-practice, and any owned files that matter. From the console run sudo userdel linuxops-practice only after confirming its identity. Review the retained home directory separately.
