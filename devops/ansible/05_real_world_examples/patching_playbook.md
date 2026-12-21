# Real-World: Rolling Patch Playbook (Debian/Ubuntu)

Patch servers in small batches, reboot only when required, and stop if too many hosts fail.

## Playbook: `playbooks/patch.yml`

```yaml
---
- name: Rolling OS patching
  hosts: debian
  become: true
  serial: "25%"                 # patch a quarter of the group at a time
  max_fail_percentage: 0        # any failure in a batch stops the rollout
  vars:
    patch_reboot: true
    patch_reboot_timeout: 900

  pre_tasks:
    - name: Show what's about to be upgraded (for the log)
      ansible.builtin.command: apt list --upgradable
      register: upgradable
      changed_when: false

    - name: Print upgradable packages
      ansible.builtin.debug:
        var: upgradable.stdout_lines

    # Example hook: drain from a load balancer before patching
    # - name: Disable in HAProxy
    #   community.general.haproxy:
    #     state: disabled
    #     host: "{{ inventory_hostname }}"
    #     backend: web
    #   delegate_to: "{{ item }}"
    #   loop: "{{ groups['loadbalancers'] }}"

  tasks:
    - name: Update cache and dist-upgrade
      ansible.builtin.apt:
        update_cache: true
        upgrade: dist
        autoremove: true
        autoclean: true
      register: apt_result

    - name: Check whether a reboot is required
      ansible.builtin.stat:
        path: /var/run/reboot-required
      register: reboot_required

    - name: Reboot if required
      ansible.builtin.reboot:
        msg: "Rebooting after patching (Ansible)"
        reboot_timeout: "{{ patch_reboot_timeout }}"
        post_reboot_delay: 10
      when:
        - patch_reboot | bool
        - reboot_required.stat.exists

    - name: Confirm the host is healthy afterwards
      ansible.builtin.command: systemctl is-system-running
      register: sys_state
      changed_when: false
      failed_when: sys_state.stdout not in ['running', 'degraded']

  post_tasks:
    - name: Summary
      ansible.builtin.debug:
        msg: >-
          {{ inventory_hostname }}: upgraded={{ apt_result.changed }},
          rebooted={{ reboot_required.stat.exists and patch_reboot | bool }},
          state={{ sys_state.stdout }}
```

## Run

```bash
# Preview (check mode shows what apt would change)
ansible-playbook -i inventories/lab/hosts.ini playbooks/patch.yml --check

# Patch one canary host first
ansible-playbook -i inventories/lab/hosts.ini playbooks/patch.yml --limit voip-staging-01

# Then everyone else, without rebooting yet
ansible-playbook -i inventories/lab/hosts.ini playbooks/patch.yml --limit 'debian:!voip-staging-01' -e patch_reboot=false
```

## Variations

- **Security updates only:** install `unattended-upgrades` and run `unattended-upgrade -v` via `command`,
  or on RHEL use `ansible.builtin.dnf: { name: "*", state: latest, security: true }`.
- **Hold critical packages** before patching:
  `ansible.builtin.dpkg_selections: { name: asterisk, selection: hold }`.
- **Maintenance window guard:** fail early outside the window:

```yaml
- name: Only patch between 01:00 and 05:00
  ansible.builtin.assert:
    that: ansible_facts['date_time']['hour'] | int in range(1, 5)
    fail_msg: "Outside maintenance window"
```

The scaffold from [../ansible_project_init.sh](../ansible_project_init.sh) includes an `apt_patching` role
with the same logic; run it with `make patch`.
