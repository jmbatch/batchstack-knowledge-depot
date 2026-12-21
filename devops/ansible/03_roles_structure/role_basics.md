# Role Basics

Roles package tasks, handlers, templates, files, and variables into a reusable unit with a standard layout.

## Create a role

```bash
ansible-galaxy role init roles/webserver
```

```text
roles/webserver/
├── defaults/main.yml    # default vars (lowest precedence, meant to be overridden)
├── vars/main.yml        # role vars (high precedence, internal constants)
├── tasks/main.yml       # entry point
├── handlers/main.yml    # handlers
├── templates/           # *.j2 files for the template module
├── files/               # static files for copy/script
├── meta/main.yml        # dependencies, platforms, galaxy info
├── meta/argument_specs.yml  # optional: typed input validation
├── tests/               # inventory + test.yml (or use Molecule)
└── README.md
```

Delete what you don't need. Only `tasks/main.yml` is required in practice.

## Minimal role

`roles/webserver/defaults/main.yml`

```yaml
webserver_port: 80
webserver_root: /var/www/html
```

`roles/webserver/tasks/main.yml`

```yaml
- name: Install nginx
  ansible.builtin.apt:
    name: nginx
    state: present
    update_cache: true
    cache_valid_time: 3600

- name: Deploy site config
  ansible.builtin.template:
    src: site.conf.j2
    dest: /etc/nginx/sites-available/default
    mode: "0644"
  notify: Reload nginx

- name: Ensure nginx is running
  ansible.builtin.service:
    name: nginx
    state: started
    enabled: true
```

`roles/webserver/handlers/main.yml`

```yaml
- name: Reload nginx
  ansible.builtin.service:
    name: nginx
    state: reloaded
```

## Using roles in a play

```yaml
- name: Web tier
  hosts: web
  become: true
  roles:
    - common
    - role: webserver
      vars:
        webserver_port: 8080
      tags: [web]
```

### Dynamic vs static inclusion inside tasks

```yaml
tasks:
  - name: Static import (parsed at playbook load; tags/when apply to every task inside)
    ansible.builtin.import_role:
      name: webserver

  - name: Dynamic include (evaluated at runtime; can loop or be conditional)
    ansible.builtin.include_role:
      name: webserver
    when: "'web' in group_names"
```

## Splitting tasks

```yaml
# roles/webserver/tasks/main.yml
- ansible.builtin.import_tasks: install.yml
- ansible.builtin.import_tasks: configure.yml
- ansible.builtin.include_tasks: "{{ ansible_facts['os_family'] | lower }}.yml"   # debian.yml / redhat.yml
```

## Dependencies (`meta/main.yml`)

```yaml
dependencies:
  - role: common
```

Dependencies run **before** the role. Prefer listing roles explicitly in the play when you can,
because hidden dependencies make playbooks harder to reason about.

## Where Ansible looks for roles

1. `roles/` next to the playbook
2. Paths in `roles_path` (ansible.cfg), default `~/.ansible/roles:/usr/share/ansible/roles:/etc/ansible/roles`
3. Collections: `namespace.collection.rolename`

See also: [galaxy_usage.md](galaxy_usage.md), [role_best_practices.md](role_best_practices.md).
