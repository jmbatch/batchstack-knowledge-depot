# File Modules: file, copy, lineinfile, blockinfile, fetch

The everyday modules for managing files, directories, links, and file contents.

| Module | Use it to... |
| --- | --- |
| `ansible.builtin.file` | Create/delete files, dirs, symlinks; set owner/mode |
| `ansible.builtin.copy` | Copy a file from the control node, or write inline `content` |
| `ansible.builtin.template` | Render a Jinja2 template ([template_module.md](template_module.md)) |
| `ansible.builtin.lineinfile` | Ensure a single line is present/absent (regex match) |
| `ansible.builtin.blockinfile` | Manage a marked multi-line block in a file |
| `ansible.builtin.fetch` | Pull a file from managed hosts to the control node |
| `ansible.builtin.stat` | Inspect a path (exists? mode? checksum?) |
| `ansible.builtin.get_url` | Download a file from a URL |

## file

```yaml
- name: Create a directory
  ansible.builtin.file:
    path: /srv/app
    state: directory
    owner: app
    group: app
    mode: "0755"           # always quote modes

- name: Create an empty file if missing (without updating its timestamp every run)
  ansible.builtin.file:
    path: /srv/app/.keep
    state: touch
    modification_time: preserve
    access_time: preserve

- name: Symlink
  ansible.builtin.file:
    src: /srv/app/releases/1.4.2
    dest: /srv/app/current
    state: link

- name: Delete a file or directory (recursive)
  ansible.builtin.file:
    path: /tmp/old-build
    state: absent

- name: Fix ownership recursively
  ansible.builtin.file:
    path: /srv/app
    owner: app
    group: app
    recurse: true
```

`state` values: `file` (default; must exist), `directory`, `link`, `hard`, `touch`, `absent`.

## copy

```yaml
- name: Copy a file from the role's files/ dir (or a path on the control node)
  ansible.builtin.copy:
    src: motd.txt
    dest: /etc/motd
    owner: root
    group: root
    mode: "0644"
    backup: true            # keep a timestamped copy of the old file

- name: Write inline content
  ansible.builtin.copy:
    dest: /etc/sysctl.d/99-lab.conf
    content: |
      net.ipv4.ip_forward = 1
      vm.swappiness = 10
    mode: "0644"

- name: Validate before replacing (sudoers example)
  ansible.builtin.copy:
    src: sudoers-ops
    dest: /etc/sudoers.d/ops
    mode: "0440"
    validate: /usr/sbin/visudo -cf %s

- name: Copy a file that's already on the remote host
  ansible.builtin.copy:
    src: /etc/nginx/nginx.conf
    dest: /root/nginx.conf.bak
    remote_src: true
```

Trailing slash on a `src` directory matters: `src: conf/` copies the **contents**, `src: conf` copies the directory itself.

## lineinfile

```yaml
- name: Ensure a setting (replace the matching line or append)
  ansible.builtin.lineinfile:
    path: /etc/ssh/sshd_config
    regexp: '^#?PasswordAuthentication'
    line: 'PasswordAuthentication no'
    validate: /usr/sbin/sshd -t -f %s
  notify: Restart ssh

- name: Remove a line
  ansible.builtin.lineinfile:
    path: /etc/hosts
    regexp: '^10\.0\.0\.99\s'
    state: absent

- name: Add a hosts entry after a marker line
  ansible.builtin.lineinfile:
    path: /etc/hosts
    line: "10.10.10.21 rhel-node1"
    insertafter: '^127\.0\.1\.1'
```

> If you find yourself writing many `lineinfile` tasks for one file, template the whole file instead.

## blockinfile

```yaml
- name: Manage a block of lines
  ansible.builtin.blockinfile:
    path: /etc/hosts
    marker: "# {mark} ANSIBLE MANAGED: lab hosts"
    block: |
      10.10.10.10 rhel-control
      10.10.10.21 rhel-node1
      10.10.10.22 rhel-node2
```

## fetch

```yaml
- name: Pull logs back to the control node
  ansible.builtin.fetch:
    src: /var/log/syslog
    dest: ./collected/          # becomes ./collected/<hostname>/var/log/syslog
    # flat: true                # write directly to dest (use a per-host filename!)
```

## stat + get_url

```yaml
- name: Check for a file
  ansible.builtin.stat:
    path: /usr/local/bin/tool
  register: tool

- name: Download only if missing, verifying the checksum
  ansible.builtin.get_url:
    url: https://example.com/tool-1.2.3-linux-amd64
    dest: /usr/local/bin/tool
    mode: "0755"
    checksum: sha256:0123456789abcdef...
  when: not tool.stat.exists
```
