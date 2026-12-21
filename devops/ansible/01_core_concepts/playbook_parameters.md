# Playbook Parameters Cheat Sheet

Keywords you can set at the **play** level (the top of each `- name: ... hosts: ...` block).

## Top-level parameters

| Parameter | Purpose | Example |
| --- | --- | --- |
| `name` | Human-readable description of the play | `name: Configure webservers` |
| `hosts` | Inventory group(s)/host(s)/pattern to target | `hosts: web` |
| `become` | Escalate privileges (sudo by default) | `become: true` |
| `become_user` | User to become | `become_user: postgres` |
| `become_method` | sudo, su, doas, ... | `become_method: sudo` |
| `remote_user` | SSH user (overrides `ansible_user` default) | `remote_user: admin` |
| `gather_facts` | Collect system info before tasks | `gather_facts: false` |
| `vars` | Inline variables | `vars: { timezone: "UTC" }` |
| `vars_files` | External YAML variable files | `vars_files: [vars/common.yml]` |
| `vars_prompt` | Ask for values at runtime | see below |
| `pre_tasks` | Tasks run before roles | |
| `roles` | Roles applied to this play | `roles: [common, web]` |
| `tasks` | Tasks run after roles | |
| `post_tasks` | Tasks run after tasks | |
| `handlers` | Tasks triggered by `notify` | |
| `tags` | Labels applied to everything in the play | `tags: [patch]` |
| `serial` | Rolling batches (number, %, or list) | `serial: "25%"` |
| `max_fail_percentage` | Abort if more than N% of a batch fails | `max_fail_percentage: 10` |
| `any_errors_fatal` | Stop all hosts if any host fails | `any_errors_fatal: true` |
| `strategy` | `linear` (default), `free`, `host_pinned` | `strategy: free` |
| `order` | Host order: `inventory`, `sorted`, `shuffle`, ... | `order: sorted` |
| `environment` | Env vars for all tasks | `environment: { http_proxy: "..." }` |
| `force_handlers` | Run handlers even if a task fails | `force_handlers: true` |
| `module_defaults` | Default args per module | see below |

Execution order within a play: **pre_tasks → (handlers) → roles → tasks → (handlers) → post_tasks → (handlers)**.

---

## Example play

```yaml
---
- name: Configure web servers
  hosts: web
  become: true
  gather_facts: true
  serial: 2                      # rolling update, two hosts at a time
  vars:
    timezone: "UTC"

  pre_tasks:
    - name: Refresh apt cache
      ansible.builtin.apt:
        update_cache: true
        cache_valid_time: 3600

  roles:
    - role: common
    - role: webserver
      vars:
        listen_port: 8080

  post_tasks:
    - name: Smoke test
      ansible.builtin.uri:
        url: "http://{{ inventory_hostname }}:8080/"
      delegate_to: localhost
      become: false
```

## `vars_prompt`

```yaml
- name: Create a user
  hosts: all
  become: true
  vars_prompt:
    - name: new_user
      prompt: "Username to create"
      private: false
    - name: new_password
      prompt: "Password"
      private: true
      encrypt: sha512_crypt   # requires passlib on the control node
      confirm: true
  tasks:
    - ansible.builtin.user:
        name: "{{ new_user }}"
        password: "{{ new_password }}"
```

## `module_defaults`

```yaml
- hosts: all
  module_defaults:
    ansible.builtin.apt:
      cache_valid_time: 3600
  tasks:
    - ansible.builtin.apt: { name: htop }   # inherits cache_valid_time
```
