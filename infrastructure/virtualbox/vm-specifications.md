# Registered VirtualBox guests

The Windows host runs VirtualBox 7.2.24. Its Ryzen 5 5625U has 6 cores and 12 logical processors, and Windows reported 15.34 GiB of physical memory. The default machine folder and all three registered configurations are on D:\VirtualBox VMs.

| Registered VM | vCPUs | RAM | VDI capacity | Proposed private IPv4 |
| --- | ---: | ---: | ---: | --- |
| linuxops-control | 2 | 2048 MiB | 15 GiB dynamic | 192.168.56.10/24 |
| linuxops-app01 | 2 | 2048 MiB | 15 GiB dynamic | 192.168.56.11/24 |
| linuxops-worker01 | 1 | 2048 MiB | 15 GiB dynamic | 192.168.56.12/24 |

| VM | Registered settings path | Attached disk path |
| --- | --- | --- |
| linuxops-control | D:\VirtualBox VMs\linuxops-control\linuxops-control.vbox | D:\VirtualBox VMs\linuxops-control\linuxops-control.vdi |
| linuxops-app01 | D:\VirtualBox VMs\linuxops-app01\linuxops-app01.vbox | D:\VirtualBox VMs\linuxops-app01\linuxops-app01.vdi |
| linuxops-worker01 | D:\VirtualBox VMs\linuxops-worker01\linuxops-worker01.vbox | D:\VirtualBox VMs\linuxops-worker01\linuxops-worker01.vdi |

Each VM has the verified Ubuntu Server 26.04.1 LTS amd64 ISO attached to the second SATA port. The VDI is attached to the first SATA port. The installer boot order is DVD, then disk. The VirtualBox network settings have been inspected. Installed OS versions and assigned guest addresses must be checked after installation.

The D: volume had about 24.47 GiB free at the Milestone 2 preflight. Recheck available disk space after each installation. Start only one installer at a time, and confirm that Windows has enough memory for parallel guest tests before running them together.

[Ubuntu release and checksum files](https://releases.ubuntu.com/26.04.1/) · [Network design](network-design.md)
