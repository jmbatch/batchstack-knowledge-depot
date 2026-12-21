# Role Best Practices

Conventions that keep roles reusable, predictable, and easy to test.

## Naming and variables

- **Prefix every role variable with the role name**: `webserver_port`, not `port`. This prevents collisions between roles.
- Put **all tunables in `defaults/main.yml`** with sane values and comments. That file is the role's public API.
- Use `vars/main.yml` only for internal constants (e.g. per-OS package names) you don't want overridden.
- Don't hard-code environment details (IPs, hostnames, secrets) in roles. Pass them in from inventory.

## Idempotency

- Running the role twice should report **0 changed** the second time.
- Prefer real modules over `command`/`shell`. When you must use them, add `creates:`, `removes:`,
  or `changed_when:` so Ansible knows when something actually changed:

```yaml
- name: Initialize the app database once
  ansible.builtin.command: /opt/app/bin/init-db
  args:
    creates: /var/lib/app/.db-initialized

- name: Read-only command
  ansible.builtin.command: /opt/app/bin/status
  register: app_status
  changed_when: false
```

## Structure

- Keep `tasks/main.yml` short. Split into `install.yml`, `configure.yml`, `service.yml`.
- Use **handlers** for restarts. Never restart unconditionally in tasks.
- Name every task (ansible-lint `name[missing]`). Names show up in logs and `--start-at-task`.
- Use FQCNs (`ansible.builtin.copy`) so it's unambiguous which module runs.
- Tag at the role level in the play (`tags: [web]`) rather than tagging every task.

## Multi-OS support

```yaml
# vars/Debian.yml
webserver_pkg: nginx
# vars/RedHat.yml
webserver_pkg: nginx
webserver_user: nginx

# tasks/main.yml
- name: Load OS-specific vars
  ansible.builtin.include_vars: "{{ ansible_facts['os_family'] }}.yml"
```

## Validate inputs (`meta/argument_specs.yml`)

```yaml
argument_specs:
  main:
    short_description: Install and configure nginx
    options:
      webserver_port:
        type: int
        default: 80
      webserver_server_name:
        type: str
        required: true
```

Ansible validates these automatically before the role runs and fails with a clear message.

## Safety

- Use `validate:` on `template`/`copy`/`lineinfile` for configs that can lock you out (sshd, sudoers).
- Mark secret-handling tasks with `no_log: true`.
- Support check mode: avoid tasks that break under `--check`, or guard them with `check_mode: false` only for read-only commands.

## Testing and quality

- Lint: `ansible-lint` ([../04_advanced/linting.md](../04_advanced/linting.md))
- Test: Molecule ([../04_advanced/testing_molecule.md](../04_advanced/testing_molecule.md))
- Document: a `README.md` listing variables, defaults, dependencies, and an example play.

## Checklist

- [ ] Variables prefixed and defaulted
- [ ] Second run reports `changed=0`
- [ ] `ansible-lint` passes
- [ ] Works with `--check --diff`
- [ ] README with example usage
