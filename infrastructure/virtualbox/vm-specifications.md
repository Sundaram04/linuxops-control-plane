# VirtualBox VM specifications

| Virtual machine and guest hostname | Role | Private IPv4 |
| --- | --- | --- |
| linuxops-control | Operator workstation | 192.168.56.10/24 |
| linuxops-app01 | Sample systemd workload and backup target | 192.168.56.11/24 |
| linuxops-worker01 | Secondary managed workload | 192.168.56.12/24 |

Allocate 2 vCPU, 2048 MiB RAM, and one 20 GiB dynamically allocated VDI per guest. Set the machine folder to the project's ignored .vms directory. Pause OneDrive sync for this folder or exclude the VM files through your sync configuration while running the VMs. Verify the Windows host can spare 6 GiB RAM plus its own workload, and reserve at least 60 GiB plus space for snapshots and the ISO. Use Ubuntu Server 24.04 LTS amd64 on the x64 Windows host.
