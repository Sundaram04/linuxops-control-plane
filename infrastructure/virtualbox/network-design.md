# Private networking design

The Windows host-only interface is named VirtualBox Host-Only Ethernet Adapter in VirtualBox and Ethernet 2 in Windows. Its address is 192.168.56.1/24. The VirtualBox DHCP server is enabled with a pool of 192.168.56.101 through 192.168.56.254. The three proposed static addresses are outside this pool. The Windows route check showed the host-only subnet on Ethernet 2 and separate Wi-Fi and WSL subnets. Windows received no reply or resolved neighbor for the proposed addresses at preflight. Confirm address availability if the host or other VMs change.

| VirtualBox adapter | Verified attachment | Guest configuration |
| --- | --- | --- |
| 1 | Per-VM NAT, no inbound port forwarding configured | DHCP for the default route and internet DNS |
| 2 | Shared Windows host-only adapter | Static /24 address with the gateway, DNS servers and search domains left blank |

Match the MAC addresses shown in the Ubuntu installer to the VM's adapter settings.

| VM | NAT MAC address | Host-only MAC address | Proposed host-only address |
| --- | --- | --- | --- |
| linuxops-control | 08:00:27:de:71:80 | 08:00:27:5a:bb:2e | 192.168.56.10/24 |
| linuxops-app01 | 08:00:27:10:4f:2b | 08:00:27:47:05:4f | 192.168.56.11/24 |
| linuxops-worker01 | 08:00:27:d5:e2:ac | 08:00:27:1d:45:1d | 192.168.56.12/24 |

After reboot, compare ip -br link, ip -br address, ip route show default and resolvectl status to the expected configuration. The route to a lab peer should use the host-only interface. The default route and internet DNS should remain on NAT. Run the [peer checks](../../docs/networking-guide.md) once the intended guests are running.

[Oracle VirtualBox networking manual](https://download.virtualbox.org/virtualbox/7.2.24/UserManual.pdf#page=154)
