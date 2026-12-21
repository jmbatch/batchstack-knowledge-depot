# Service Modules: service, systemd_service

Start, stop, restart, enable services, and manage systemd units.

| Module | Notes |
| --- | --- |
| `ansible.builtin.service` | Init-system agnostic (systemd, sysvinit, OpenRC, ...) |
| `ansible.builtin.systemd_service` | systemd-specific features (`daemon_reload`, `masked`, `scope`). `ansible.builtin.systemd` is the same module under its older name |
| `ansible.builtin.service_facts` | Gather the state of all services into `ansible_facts.services` |

## service

```yaml
- name: Ensure nginx is running and enabled at boot
  ansible.builtin.service:
    name: nginx
    state: started
    enabled: true
```

`state` values:

| Value | Idempotent? | Effect |
| --- | --- | --- |
| `started` | Yes | Start if stopped |
| `stopped` | Yes | Stop if running |
| `restarted` | No (always acts) | Stop + start. Usually belongs in a **handler** |
| `reloaded` | No (always acts) | Reload config without dropping connections (if supported) |

## systemd_service

```yaml
- name: Install a custom unit
  ansible.builtin.copy:
    dest: /etc/systemd/system/myapp.service
    mode: "0644"
    content: |
      [Unit]
      Description=My App
      After=network-online.target
      Wants=network-online.target

      [Service]
      User=myapp
      ExecStart=/opt/myapp/bin/myapp
      Restart=on-failure

      [Install]
      WantedBy=multi-user.target
  notify: Restart myapp

- name: Reload systemd and start the unit
  ansible.builtin.systemd_service:
    name: myapp
    state: started
    enabled: true
    daemon_reload: true

- name: Mask a service so nothing can start it
  ansible.builtin.systemd_service:
    name: bluetooth
    masked: true
    state: stopped

- name: User-level unit (systemctl --user)
  ansible.builtin.systemd_service:
    name: syncthing
    scope: user
    state: started
  become: false
```

## Handler pattern

```yaml
handlers:
  - name: Restart myapp
    ansible.builtin.systemd_service:
      name: myapp
      state: restarted
      daemon_reload: true
```

## Checking service state

```yaml
- name: Gather service facts
  ansible.builtin.service_facts:

- name: Show if docker is running
  ansible.builtin.debug:
    msg: "{{ ansible_facts.services['docker.service'].state | default('not installed') }}"
```

## Containers note

The `service` module needs a real init system. In minimal containers without systemd (like the
Alpine targets from [../bootstrap_docker_ansible_hosts.sh](../bootstrap_docker_ansible_hosts.sh)),
service tasks will fail. Test service logic on VMs, or use systemd-enabled images in Molecule.
