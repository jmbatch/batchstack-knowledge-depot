# RHEL Lab on Hyper-V

Build a three-VM RHEL lab (one control node, two managed nodes) on Windows Hyper-V for RHCSA practice
and Ansible automation. Each step has GUI instructions plus PowerShell equivalents where useful.

**Requirements:** Windows 10/11 **Pro, Enterprise, or Education** (Hyper-V isn't available on Home),
CPU virtualization enabled in firmware, ~10 GB free RAM, ~120 GB disk.

---

## 1. Enable Hyper-V

Open **PowerShell as Administrator**:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All
# equivalent: dism.exe /Online /Enable-Feature /FeatureName:Microsoft-Hyper-V /All
```

Reboot when prompted.

GUI alternative: **Control Panel → Programs → Turn Windows features on or off → Hyper-V**, and tick both
**Hyper-V Platform** and **Hyper-V Management Tools**.

---

## 2. Verify virtualization support

```powershell
systeminfo | Select-String "Hyper-V"
```

Before Hyper-V is enabled you should see:

```text
Hyper-V Requirements:
  VM Monitor Mode Extensions: Yes
  Virtualization Enabled In Firmware: Yes
  Second Level Address Translation: Yes
```

After it's enabled (or if WSL2 is already in use), this changes to
`A hypervisor has been detected. Features required for Hyper-V will not be displayed.`, which is fine.

If **Virtualization Enabled In Firmware = No**, enable it in BIOS/UEFI: **Intel VT-x** on Intel or **SVM / AMD-V** on AMD.

---

## 3. Open Hyper-V Manager

It's installed with the feature: **Start → Hyper-V Manager**. This is your control panel for the lab.

---

## 4. Lab architecture

```text
                 Home LAN / Internet
                         |
          [lab-external]  (External switch, DHCP from your router)
              |               |               |
        rhel-control      rhel-node1      rhel-node2
              |               |               |
          [lab-mgmt]  10.10.10.0/24  (Internal switch: SSH/Ansible)
              |               |               |
          [lab-data]  10.20.20.0/24  (Private switch: services/clustering)
```

| Network | Hyper-V switch type | Purpose | Addressing |
| --- | --- | --- | --- |
| lab-external | External (bridged to your NIC) | Internet, dnf repos, SSH from your desk | DHCP from your router |
| lab-mgmt | Internal (VMs + Windows host) | SSH / Ansible / Cockpit | Static 10.10.10.0/24 |
| lab-data | Private (VMs only) | Service traffic, clustering, isolation exercises | Static 10.20.20.0/24 |

Static lab addresses go on the **internal/private** switches only. Putting static 10.x addresses on
the external switch would collide with your home network's DHCP range.

This lets you practice routing, firewalld zones, service isolation, and multi-interface hosts.

---

## 5. Create virtual switches

**Hyper-V Manager → Virtual Switch Manager**, or PowerShell (as Administrator):

```powershell
Get-NetAdapter                                  # find your physical NIC name
New-VMSwitch -Name "lab-external" -NetAdapterName "Ethernet" -AllowManagementOS $true
New-VMSwitch -Name "lab-mgmt" -SwitchType Internal
New-VMSwitch -Name "lab-data" -SwitchType Private

# Give the Windows host an IP on lab-mgmt so you can SSH to VMs directly
New-NetIPAddress -InterfaceAlias "vEthernet (lab-mgmt)" -IPAddress 10.10.10.1 -PrefixLength 24
```

> **Wi-Fi only?** External switches on wireless adapters are often unreliable. Use Hyper-V's built-in
> **Default Switch** (NAT with internet access) instead of `lab-external`.

---

## 6. Prepare storage

```text
D:\hyperv-labs
 └─ rhel
     ├─ base-images      # ISOs
     ├─ control
     ├─ node1
     └─ node2
```

```powershell
New-Item -ItemType Directory -Force -Path D:\hyperv-labs\rhel\base-images, D:\hyperv-labs\rhel\control, D:\hyperv-labs\rhel\node1, D:\hyperv-labs\rhel\node2
```

---

## 7. Download RHEL

1. Join the free **Red Hat Developer** program (no-cost subscription, up to 16 systems): <https://developers.redhat.com/products/rhel/download>
2. Download the **RHEL 9.x or 10.x x86_64 DVD ISO** (the full DVD lets you install offline. The *boot* ISO needs network repos during install).
3. Save it to `D:\hyperv-labs\rhel\base-images`.

The RHCSA (EX200) exam tracks a specific RHEL major version. Check the current exam objectives and use that version.

---

## 8. Create the control node VM

| Option | Value |
| --- | --- |
| Generation | **Generation 2** |
| Memory | 4096 MB (Dynamic Memory OK) |
| vCPU | 2 |
| Disk | 40 GB (dynamically expanding VHDX) |
| Network adapters | lab-external, lab-mgmt, lab-data |

> **Important: Secure Boot template.** Gen 2 VMs default to the *Microsoft Windows* Secure Boot
> template, and RHEL **won't boot** with it. In **VM Settings → Security**, set the template to
> **Microsoft UEFI Certificate Authority** (or disable Secure Boot).

PowerShell equivalent:

```powershell
$vm = "rhel-control"; $path = "D:\hyperv-labs\rhel\control"
New-VM -Name $vm -Generation 2 -MemoryStartupBytes 4GB -Path $path `
  -NewVHDPath "$path\$vm.vhdx" -NewVHDSizeBytes 40GB -SwitchName "lab-external"
Set-VMProcessor -VMName $vm -Count 2
Set-VMMemory -VMName $vm -DynamicMemoryEnabled $true -MinimumBytes 2GB -MaximumBytes 4GB
Add-VMNetworkAdapter -VMName $vm -SwitchName "lab-mgmt"
Add-VMNetworkAdapter -VMName $vm -SwitchName "lab-data"
Set-VMFirmware -VMName $vm -SecureBootTemplate "MicrosoftUEFICertificateAuthority"
Add-VMDvdDrive -VMName $vm -Path "D:\hyperv-labs\rhel\base-images\rhel-9.x-x86_64-dvd.iso"
Set-VMFirmware -VMName $vm -FirstBootDevice (Get-VMDvdDrive -VMName $vm)
Start-VM $vm; vmconnect localhost $vm
```

Install RHEL normally (a "Server" or "Minimal" base environment is fine). Create an admin user
and tick **Make this user administrator** (adds it to `wheel`).

---

## 9. Register the system

Without a registered subscription, `dnf` has **no repositories**:

```bash
sudo rhc connect -u <redhat-username> -p '<password>'      # RHEL 9.x+/10 (also enables Insights)
# or the classic way:
sudo subscription-manager register --username <redhat-username>
sudo subscription-manager status
dnf repolist      # should list BaseOS and AppStream
```

---

## 10. Configure control node networking

Check interfaces (names vary, e.g. `eth0`/`eth1`/`eth2` on Hyper-V):

```bash
ip -br addr
nmcli device status
```

Match each interface to its switch by MAC address (`Get-VMNetworkAdapter -VMName rhel-control` in
PowerShell shows each adapter's MAC and switch).

Assign static IPs on the lab networks with NetworkManager:

```bash
# lab-mgmt (adjust the interface name)
sudo nmcli con add type ethernet ifname eth1 con-name lab-mgmt \
  ipv4.method manual ipv4.addresses 10.10.10.10/24 ipv6.method disabled
# lab-data
sudo nmcli con add type ethernet ifname eth2 con-name lab-data \
  ipv4.method manual ipv4.addresses 10.20.20.10/24 ipv6.method disabled
sudo nmcli con up lab-mgmt && sudo nmcli con up lab-data
ip -br addr
```

No gateway on the lab networks: internet traffic keeps using the external interface's DHCP default route.

---

## 11. Install useful tooling on the control node

```bash
sudo dnf update -y
sudo dnf install -y vim git tmux bash-completion ansible-core cockpit
sudo systemctl enable --now cockpit.socket
sudo firewall-cmd --permanent --add-service=cockpit && sudo firewall-cmd --reload
```

Cockpit is then at `https://10.10.10.10:9090` from the Windows host.

---

## 12. Create worker nodes

Repeat steps 8–10 for `rhel-node1` and `rhel-node2` with lighter settings:

| Setting | Value |
| --- | --- |
| vCPU | 2 |
| RAM | 2048 MB |
| Disk | 30 GB |
| Network adapters | lab-external, lab-mgmt, lab-data |

Static IPs:

| Host | lab-mgmt | lab-data |
| --- | --- | --- |
| rhel-control | 10.10.10.10 | 10.20.20.10 |
| rhel-node1 | 10.10.10.21 | 10.20.20.21 |
| rhel-node2 | 10.10.10.22 | 10.20.20.22 |

> Tip: install one node, run `sudo subscription-manager unregister` + clean up, shut it down, and use
> it as a template (copy the VHDX) to save time. Remember to change the hostname and machine-id
> (`sudo rm /etc/machine-id && sudo systemd-machine-id-setup`) on each clone.

---

## 13. Configure hostnames

On each system:

```bash
sudo hostnamectl set-hostname rhel-node1      # rhel-control / rhel-node2 respectively
```

Add entries to `/etc/hosts` on **all** nodes:

```bash
sudo tee -a /etc/hosts > /dev/null <<'EOF'
10.10.10.10 rhel-control
10.10.10.21 rhel-node1
10.10.10.22 rhel-node2
EOF
```

---

## 14. Configure SSH key access

On the control node, as your admin user:

```bash
ssh-keygen -t ed25519
ssh-copy-id rhel-node1
ssh-copy-id rhel-node2
ssh rhel-node1 hostname      # should not prompt for a password
```

See [ssh/passwordless_ssh_auth.md](ssh/passwordless_ssh_auth.md) for details.

---

## 15. Create an Ansible inventory

On the control node:

```bash
mkdir -p ~/lab && cd ~/lab
cat > inventory <<'EOF'
[servers]
rhel-node1
rhel-node2
EOF

cat > ansible.cfg <<'EOF'
[defaults]
inventory = ./inventory
EOF

ansible all -m ping             # uses ./ansible.cfg → ./inventory
ansible all -b -K -a "dnf -q check-update"   # -K: sudo password
```

Next: [../devops/ansible/README.md](../devops/ansible/README.md).

---

## 16. Take checkpoints (snapshots)

**Right-click VM → Checkpoint**, or:

```powershell
Get-VM rhel-* | Checkpoint-VM -SnapshotName "clean-install"
Restore-VMCheckpoint -VMName rhel-node1 -Name "clean-install" -Confirm:$false
```

Take one after a clean install. Checkpoints are extremely useful for:

* practicing system breakage and recovery (root password reset, broken fstab)
* SELinux experiments
* storage labs

---

## 17. Labs you can now run

With this architecture you can practice nearly every RHCSA topic.

| Area | Topics |
| --- | --- |
| Storage | partitioning, LVM (create/extend/resize), Stratis, swap, NFS/autofs mounts, VDO via LVM (`lvcreate --type vdo`) |
| Networking | `nmcli`, bonding/teaming, VLANs, static routes, firewalld zones |
| Security | SELinux contexts/booleans/ports (`semanage`, `restorecon`), `auditd`, sudo rules |
| Services | systemd units/targets, `chronyd`, scheduled jobs (cron/systemd timers), containers with Podman |
| Automation | Ansible playbooks, provisioning, config enforcement |

Add extra virtual disks to nodes for storage labs:

```powershell
New-VHD -Path D:\hyperv-labs\rhel\node1\data1.vhdx -SizeBytes 10GB -Dynamic
Add-VMHardDiskDrive -VMName rhel-node1 -Path D:\hyperv-labs\rhel\node1\data1.vhdx
```

---

## 18. Resource usage

| VM | RAM | vCPU |
| --- | --- | --- |
| control | 4 GB | 2 |
| node1 | 2 GB | 2 |
| node2 | 2 GB | 2 |
| **Total** | **~8 GB** | **6** |

vCPUs can be over-committed. RAM is the real limit, so leave at least 4–6 GB for Windows.

---

## 19. Optional expansion

| VM | Purpose |
| --- | --- |
| freeipa | Identity management (LDAP/Kerberos/DNS) |
| gitlab / gitea | Repos and CI for your automation |
| nfs-server | Shared storage |
| monitoring | Prometheus / Grafana |

This turns your workstation into a **tiny enterprise environment**.

---

## A guiding idea

Treat the control node like **a real infrastructure control plane**. Everything (SSH, Ansible, Git,
automation) happens from there.

The first time you destroy every node and rebuild them automatically with Ansible, you stop
administering individual machines and start administering *systems*.
