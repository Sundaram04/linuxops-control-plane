# Private networking design

Adapter 1 uses ordinary VirtualBox NAT, with DHCP in the guest for outbound connectivity and DNS. Leave its forwarding table empty. Attach Adapter 2 to the same Windows Host-Only Adapter for all three VMs. Configure the host bridge address as 192.168.56.1/24 and turn off VirtualBox DHCP for that host-only adapter. Netplan assigns static private guest IPs without a gateway or DNS configuration on Adapter 2.

Before creating the adapter, run Get-NetRoute -AddressFamily IPv4 and Get-NetIPAddress -AddressFamily IPv4 on Windows. Inspect overlapping and encompassing subnets, including VPN routes. In VirtualBox Network Manager, inspect existing adapters. Reuse an existing adapter only if it is dedicated to this lab and matches the design. If there is an overlap, select another unused private /24 and update the host adapter, inventory, per-VM Netplan, /etc/hosts, SSH tests, and UFW rules consistently.

Verify each VM with ip -br address, ip route show default, and ip route get PEER_PRIVATE_IP. The peer route must use Adapter 2. The default route and DNS should remain on NAT. The [VM setup](setup-guide.md) gives the installation sequence.

[Oracle VirtualBox networking manual](https://www.virtualbox.org/manual/topics/networkingdetails.html)
