# Variables & Facts Cheat Sheet

Define values once and reuse them, and use facts Ansible discovers about each host.

## Variables

### Defining

```yaml
vars:
  app_port: 8080
  app_packages: [nginx, curl]
  app:
    name: myapp
    user: svc_myapp
```

Variable names: letters, digits, and underscores; must start with a letter or underscore. No dashes or dots.

### Using

```yaml
- name: Print a variable
  ansible.builtin.debug:
    msg: "{{ app.name }} runs on port {{ app_port }} as {{ app['user'] }}"
```

### Defaults and filters

```yaml
msg: "{{ http_proxy | default('none') }}"   # fallback if undefined
port: "{{ app_port | int + 1 }}"
```

### Registering task output

```yaml
- name: Get kernel version
  ansible.builtin.command: uname -r
  register: kernel
  changed_when: false

- ansible.builtin.debug:
    var: kernel.stdout
```

### Setting variables at runtime

```yaml
- name: Compute a value
  ansible.builtin.set_fact:
    backup_dir: "/backups/{{ inventory_hostname }}/{{ ansible_facts['date_time']['date'] }}"
```

## Precedence

Ansible has [22 precedence levels](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_variables.html#understanding-variable-precedence).
The ones you'll actually use, **lowest → highest**:

1. Role defaults (`roles/x/defaults/main.yml`): meant to be overridden
2. Inventory `group_vars/all` → `group_vars/<group>`
3. Inventory `host_vars/<host>`
4. Host facts / `set_fact` (cacheable)
5. Play `vars`, `vars_prompt`, `vars_files`
6. Role vars (`roles/x/vars/main.yml`): hard to override on purpose
7. Block / task `vars`, `include_vars`
8. `set_fact` / `register`
9. Role and include params
10. **Extra vars (`-e`)**: always win

Rule of thumb: put tunables in **role defaults**, environment specifics in **group_vars/host_vars**,
and use `-e` only for one-off overrides.

## Magic variables

| Variable | Meaning |
| --- | --- |
| `inventory_hostname` | The host's name as written in the inventory |
| `group_names` | Groups the current host belongs to |
| `groups` | All groups → hosts (`groups['web']`) |
| `hostvars` | Other hosts' variables (`hostvars['db-01']['ansible_host']`) |
| `ansible_play_hosts` | Hosts still active in the current play |
| `role_path` | Path of the currently running role |

## Facts

Facts are system information gathered by the `setup` module at the start of a play.

### Enable/disable

```yaml
- hosts: all
  gather_facts: true   # or false to speed up plays that don't need facts
```

### Use in tasks

Prefer the `ansible_facts` dictionary. The top-level `ansible_*` names still work but are
controlled by `inject_facts_as_vars` and may be deprecated in future.

```yaml
- ansible.builtin.debug:
    msg: >-
      {{ inventory_hostname }} runs {{ ansible_facts['distribution'] }}
      {{ ansible_facts['distribution_version'] }} with
      {{ ansible_facts['memtotal_mb'] }} MB RAM, IP {{ ansible_facts['default_ipv4']['address'] }}
```

Common facts: `distribution`, `distribution_major_version`, `os_family`, `hostname`, `fqdn`,
`default_ipv4.address`, `processor_vcpus`, `memtotal_mb`, `mounts`, `interfaces`, `virtualization_type`.

### Gather manually

```bash
ansible all -m setup
ansible all -m setup -a "filter=ansible_distribution*"
ansible all -m setup -a "gather_subset=network"
```

### Custom (local) facts

Drop an INI/JSON file (or an executable that prints JSON) on the managed host:

```bash
# /etc/ansible/facts.d/app.fact
[general]
version=1.4.2
```

Then read it as `ansible_facts['ansible_local']['app']['general']['version']`.

### Fact caching

Speed up repeated runs by caching facts (in `ansible.cfg`):

```ini
[defaults]
gathering = smart
fact_caching = jsonfile
fact_caching_connection = .facts
fact_caching_timeout = 86400
```

## Group/host vars

- `group_vars/all.yml` applies to all hosts
- `group_vars/debian.yml` applies only to the `debian` group
- `host_vars/web-01.yml` applies only to that host
- Either can be a **directory** (`group_vars/web/main.yml`, `group_vars/web/vault.yml`) to split plain and encrypted vars. See [../04_advanced/vault.md](../04_advanced/vault.md).
