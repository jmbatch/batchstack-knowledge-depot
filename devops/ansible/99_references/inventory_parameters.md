# Inventory Parameters (Behavioral Variables)

Variables that change **how** Ansible connects to and runs on a host. Set them per host, per group
(`group_vars/`), or in `[group:vars]`. See [../00_basics/04_inventory_basics.md](../00_basics/04_inventory_basics.md).

## Connection

| Variable | Default | Meaning |
| --- | --- | --- |
| `ansible_host` | inventory name | Address to connect to |
| `ansible_port` | 22 | SSH port |
| `ansible_user` | current user | SSH login user |
| `ansible_password` | | SSH password (use Vault; prefer keys) |
| `ansible_connection` | `ssh` | `ssh`, `local`, `paramiko`, `docker`, `community.docker.docker_api`, `winrm`, `psrp`, `ansible.netcommon.network_cli`, ... |
| `ansible_ssh_private_key_file` | | Private key to use |
| `ansible_ssh_common_args` | | Extra args for ssh/scp/sftp (e.g. jump host) |
| `ansible_ssh_extra_args` | | Extra args for ssh only |
| `ansible_ssh_pipelining` | config | Override pipelining per host |
| `ansible_shell_type` | `sh` | `sh`, `csh`, `fish`, `powershell` |
| `ansible_python_interpreter` | auto | Python on the managed node, e.g. `/usr/bin/python3` |

## Privilege escalation

| Variable | Meaning |
| --- | --- |
| `ansible_become` | `true` to escalate for every task |
| `ansible_become_method` | `sudo` (default), `su`, `doas`, `pbrun`, `runas` (Windows) |
| `ansible_become_user` | Target user (default `root`) |
| `ansible_become_password` | sudo password (Vault it!) |
| `ansible_become_flags` | Extra flags for the become method |

## Network devices

| Variable | Meaning |
| --- | --- |
| `ansible_network_os` | `cisco.ios.ios`, `arista.eos.eos`, `junipernetworks.junos.junos`, ... |
| `ansible_connection` | `ansible.netcommon.network_cli`, `ansible.netcommon.netconf`, `ansible.netcommon.httpapi` |

## Windows

| Variable | Example |
| --- | --- |
| `ansible_connection` | `winrm` or `psrp` (or `ssh` with OpenSSH on Windows) |
| `ansible_winrm_transport` | `ntlm`, `kerberos`, `credssp` |
| `ansible_port` | `5986` (HTTPS) |

## Examples

```ini
[web]
web-01 ansible_host=10.0.0.11
web-02 ansible_host=10.0.0.12 ansible_port=2222

[db]
db-01 ansible_host=10.0.1.10 ansible_user=dbadmin

[local]
localhost ansible_connection=local ansible_python_interpreter=/usr/bin/python3

[containers]
alpine1 ansible_connection=community.docker.docker

# Reach a private subnet through a bastion
[private:vars]
ansible_ssh_common_args='-o ProxyJump=admin@bastion.example.com'

[all:vars]
ansible_user=admin
ansible_ssh_private_key_file=~/.ssh/id_ed25519
```

YAML equivalent:

```yaml
all:
  vars:
    ansible_user: admin
  children:
    web:
      hosts:
        web-01: { ansible_host: 10.0.0.11 }
        web-02: { ansible_host: 10.0.0.12, ansible_port: 2222 }
```
