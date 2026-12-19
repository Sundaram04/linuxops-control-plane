# Install Ubuntu on the registered VirtualBox guests

The three VMs already exist under D:\VirtualBox VMs. Check the [registered specifications](vm-specifications.md) and resume an existing saved VM from VirtualBox Manager. If the lab needs to be rebuilt later, compare the ISO hash with the [Ubuntu release checksum listing](https://releases.ubuntu.com/26.04.1/SHA256SUMS) and register the VMs on D: using the recorded specifications.

1. Boot linuxops-control from the verified Ubuntu Server 26.04.1 LTS ISO. Choose a language and keyboard, then select the minimized server install if it is offered.
2. At Network connections, identify the interfaces by MAC using the [network design](network-design.md). Keep NAT on DHCP. For the host-only interface choose Edit IPv4 and Manual. Enter the network 192.168.56.0/24 and the planned address for this VM. Leave the gateway, name servers and search domains blank. Leave the proxy blank unless the host actually uses one and allow the Ubuntu archive mirror check to finish.
3. Select the empty 15 GiB VirtualBox VDI for guided storage. The storage confirmation applies only to that guest disk. Use the VM name as the server hostname. Enter the administrator name, username and password directly into the VM console.
4. Select Install OpenSSH server. Keep password access available during setup until key-based access has been verified. Skip optional server snaps unless the lab needs one. Wait for installation to complete.
5. Select Reboot Now. When prompted, remove the ISO through Devices → Optical Drives in VirtualBox and press Enter. Confirm the next login prompt is for the installed hostname.
6. Verify hostnamectl, cat /etc/os-release, ip -br address, ip route and resolvectl status at the guest console. Compare the private address and routes to the network design. Recheck free space on D: before starting the next installer. Repeat for linuxops-app01 and linuxops-worker01 using their own hostnames and IP addresses.
7. Follow the [guest administration guide](../../docs/installation-guide.md) to verify packages, SSH and UFW. Record actual results after running each check.

If the installer leaves the private interface unconfigured, back up the existing Netplan files and adapt the [host-only example](../configs/host-only.netplan.yaml.example) to the verified interface and IP. Reconcile any existing stanza before applying. At the console, run sudo netplan generate and sudo netplan try, and verify the NAT and host-only routes before accepting the change.

[Canonical installer walkthrough](https://canonical-subiquity.readthedocs-hosted.com/en/latest/tutorial/screen-by-screen.html)
