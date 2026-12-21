# Inventory Basics

Define which hosts Ansible manages, how to reach them, and how they're grouped.

## What is an Inventory?

- Tells Ansible **which hosts** to manage.
- Can be **static** (INI/YAML file) or **dynamic** (cloud plugin).

---

## Static INI Example

```ini
[debian]
voip-staging-01 ansible_host=192.0.2.21
voip-staging-02 ansible_host=192.0.2.22

[web]
web-01 ansible_host=192.0.2.31

[all:vars]
ansible_user=admin
ansible_become=yes
```

## Static YAML Example

```yaml
all:
  children:
    debian:
      hosts:
        voip-staging-01:
          ansible_host: 192.0.2.21
        voip-staging-02:
          ansible_host: 192.0.2.22
    web:
      hosts:
        web-01:
          ansible_host: 192.0.2.31
  vars:
    ansible_user: admin
    ansible_become: true
```

## Inventory Commands

```bash
# Show inventory structure
ansible-inventory -i inventories/lab/hosts.ini --graph

# Dump as JSON
ansible-inventory -i inventories/lab/hosts.ini --list
```

## Special vars

| Variable | Meaning |
| --- | --- |
| `ansible_host` | IP or DNS name to connect to (when the inventory name is just an alias) |
| `ansible_user` | SSH user |
| `ansible_port` | SSH port (default 22) |
| `ansible_become` | Escalate privileges (sudo) for every task |
| `ansible_ssh_private_key_file` | Path to the private key |
| `ansible_python_interpreter` | Python path on the managed node (rarely needed with modern Ansible) |
| `ansible_connection` | `ssh` (default), `local`, `docker`, `winrm`, ... |

Full list: [../99_references/inventory_parameters.md](../99_references/inventory_parameters.md)

## Host ranges and nested groups

```ini
[web]
web-[01:05].example.com        # web-01 ... web-05

[db]
db-[a:c].example.com           # db-a, db-b, db-c

[prod:children]                # a group of groups
web
db
```

## Where variables go

Instead of piling vars into the inventory file, put them next to it. Ansible loads these automatically:

```text
inventories/lab/
├── hosts.ini
├── group_vars/
│   ├── all.yml          # every host
│   └── web.yml          # hosts in [web]
└── host_vars/
    └── web-01.yml       # just web-01
```
