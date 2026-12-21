# Ad-Hoc Commands vs Playbooks

When to reach for a one-liner and when to write it down. Full command lists: [06_adhoc_commands.md](06_adhoc_commands.md), [07_playbook_commands.md](07_playbook_commands.md).

## Ad-Hoc Commands

- Quick one-liners for testing or small tasks.
- Syntax: `ansible <host-pattern> -m <module> -a "<args>"`

### Examples

```bash
# Ping all hosts
ansible all -m ping

# Install htop
ansible debian -m apt -a "name=htop state=present" --become

# Check uptime
ansible voip-staging-01 -m command -a "uptime"
```

- Pros: quick, no file needed.
- Cons: not reusable, not documented.

## Playbooks

- YAML files that define repeatable automation.
- Syntax: `ansible-playbook -i <inventory> <file>.yml`

### Example

```yaml
---
- name: Install base packages
  hosts: debian
  become: yes
  tasks:
    - name: Install htop
      ansible.builtin.apt:
        name: htop
        state: present
```

Run it:

```bash
ansible-playbook -i hosts.ini base.yml --check --diff   # preview
ansible-playbook -i hosts.ini base.yml                  # apply
```

## Rule of thumb

| Use ad-hoc when... | Use a playbook when... |
| --- | --- |
| Checking something (uptime, disk, a fact) | You'll do it again |
| Fixing one thing right now | It has more than one step |
| Exploring a module's behavior | Others need to review or repeat it |
| | It belongs in version control |
