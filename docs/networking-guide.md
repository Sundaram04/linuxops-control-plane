# Diagnose the private lab network

Run these commands from every guest, substituting the peer and private interface. Compare the observed paths with the [inventory](../infrastructure/inventory/hosts.ini).

~~~bash
ip -br addr
ip -br link
ip route show
ip route get 192.168.56.11
ip neigh
ping -c 2 192.168.56.11
traceroute -n -m 5 192.168.56.11
getent hosts linuxops-app01
resolvectl status
dig +time=2 +tries=1 example.com
nslookup example.com
nc -vz -w 3 linuxops-app01 22
sudo ss -lntp 'sport = :22'
curl -I --max-time 8 https://example.com
~~~

The /24 prefix defines the local address range. VirtualBox NAT supplies a DHCP lease and a default route on the first adapter. The host-only adapter uses a static address and directly reaches peers using ARP. Inspect networkctl status for the NAT adapter, sudo journalctl -u systemd-networkd -b, and resolvectl status when a lease or resolver is missing. Never renew or reapply a lab interface from the SSH session you depend on. Use the console and sudo netplan try.

| Symptom | Check |
| --- | --- |
| Hostname fails but the direct IP succeeds | Compare getent, /etc/hosts, and dig. getent follows NSS and can resolve a hosts-file entry even when DNS is unavailable. |
| Direct IP fails and ip route get reports the wrong interface | Verify the prefix and both VirtualBox adapters. Check ip neigh for INCOMPLETE or FAILED on the host-only link. |
| TCP times out | Compare listener and UFW state on the destination. If authorized, use sudo tcpdump -nn -i enp0s8 -c 10 'tcp port 22 and host 192.168.56.10' in the lab to see whether connection packets arrive. |
| Connection refused | Inspect the destination TCP listener and firewall reject rules. |
| TCP connects but the application fails | Inspect application protocol output, unit state, and journal entries. For SSH, use ssh -v with a verified host key. |

On each VM run the [connectivity test](../tests/test-network-connectivity.sh) with the other two hosts. Example from control:

~~~bash
bash tests/test-network-connectivity.sh --interface enp0s8 --dns example.com \
  --tcp linuxops-app01 22 --tcp linuxops-worker01 22
~~~

Add --gateway with a known ICMP-responsive gateway when appropriate. A NAT gateway can drop ICMP while still forwarding traffic. To verify DNS separately from NSS, run dig as shown above and record the returned status and answer. Use the [DNS drill](../incidents/dns-resolution-failure.md) to test an expected failure.
