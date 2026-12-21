# Dynamic Inventory

Build inventory from a live source (cloud API, hypervisor, CMDB) instead of a static file.
Modern Ansible uses **inventory plugins** configured with a YAML file. Old-style executable
inventory scripts still work but are legacy.

## How it works

1. Install the collection that provides the plugin (e.g. `amazon.aws`).
2. Write a YAML config whose filename ends the way the plugin expects (e.g. `*.aws_ec2.yml`).
3. Point `-i` at that file (or a directory containing it).

```bash
ansible-doc -t inventory -l               # list available inventory plugins
ansible-doc -t inventory amazon.aws.aws_ec2
```

## Example: AWS EC2

```bash
ansible-galaxy collection install amazon.aws
pip install boto3 botocore                # in the same venv as Ansible
```

`inventories/aws/prod.aws_ec2.yml`

```yaml
plugin: amazon.aws.aws_ec2
regions:
  - us-east-1
filters:
  instance-state-name: running
  tag:Environment: prod
hostnames:
  - tag:Name
  - private-ip-address
compose:
  ansible_host: private_ip_address        # connect via private IP (VPN/bastion)
keyed_groups:
  - key: tags.Role                        # tag Role=web → group role_web
    prefix: role
  - key: placement.availability_zone
    prefix: az
groups:
  bastions: "'bastion' in (tags.Name | default(''))"
```

Credentials come from the standard AWS chain (env vars, `~/.aws/credentials`, instance role).
See [../../aws/aws_cli_reference.md](../../aws/aws_cli_reference.md).

```bash
ansible-inventory -i inventories/aws/prod.aws_ec2.yml --graph
ansible -i inventories/aws/prod.aws_ec2.yml role_web -m ping
```

## Other common plugins

| Plugin | Collection | Source |
| --- | --- | --- |
| `amazon.aws.aws_ec2` | amazon.aws | AWS EC2 |
| `azure.azcollection.azure_rm` | azure.azcollection | Azure VMs |
| `google.cloud.gcp_compute` | google.cloud | GCP |
| `community.vmware.vmware_vm_inventory` | community.vmware | vSphere |
| `community.general.proxmox` | community.general | Proxmox VE |
| `community.docker.docker_containers` | community.docker | Local Docker containers |
| `community.libvirt.libvirt` | community.libvirt | KVM/libvirt |
| `ansible.builtin.constructed` | builtin | Build groups from vars of other inventories |

## Example: Docker containers as inventory

```yaml
# inventory/docker.docker.yml
plugin: community.docker.docker_containers
connection_type: docker-cli
keyed_groups:
  - key: docker_config.Labels['ansible_group'] | default('ungrouped')
    prefix: ""
    separator: ""
```

## Mixing static and dynamic

Point `-i` at a **directory**: Ansible loads every inventory source in it, and `group_vars/` /
`host_vars/` next to them apply to dynamic hosts too.

```text
inventories/prod/
├── 01-static.ini
├── 02-aws.aws_ec2.yml
└── group_vars/
    └── role_web.yml
```

## Caching (fewer API calls)

```yaml
cache: true
cache_plugin: ansible.builtin.jsonfile
cache_connection: .inventory_cache
cache_timeout: 600
```

Refresh with `ansible-inventory --flush-cache --graph`.
