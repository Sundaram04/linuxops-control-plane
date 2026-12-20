# Phase 1 architecture

Three Ubuntu Server 26.04.1 LTS guests on one Windows host provide independent kernels, systemd instances, filesystems, and firewalls. The control guest is the operator workstation. The application guest hosts the sample unit and test data. The worker guest provides a second independently managed workload environment.

~~~text
Windows host (.1)
       |
       | VirtualBox host-only 192.168.56.0/24
       |------- linuxops-control  (.10)
       |------- linuxops-app01    (.11)
       '------- linuxops-worker01 (.12)

Each guest also has its own NAT adapter for outbound package and DNS traffic.
~~~

SSH listens on TCP 22 and UFW permits it from the host-only subnet through the private interface. The sample workload uses the system journal for output and needs no inbound port. Credentials are created locally for the lab and excluded from the repository.

See the [VM setup](../infrastructure/virtualbox/setup-guide.md), [network design](../infrastructure/virtualbox/network-design.md), and [inventory](../infrastructure/inventory/hosts.ini). IPs are proposed until recorded in the test report.
