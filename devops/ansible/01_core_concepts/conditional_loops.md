# Conditionals & Loops Cheat Sheet

Run tasks only when it makes sense (`when`) and repeat tasks over data (`loop`).

## Conditionals

### `when`

`when` takes a raw Jinja2 expression, so **don't** wrap it in `{{ }}`.

```yaml
- name: Only run on Debian-family hosts
  ansible.builtin.apt:
    name: nginx
    state: present
  when: ansible_facts['os_family'] == "Debian"
```

### Combining conditions

```yaml
# and / or on one line
when: ansible_facts['distribution'] == "Ubuntu" and ansible_facts['distribution_major_version'] == "24"

# a list means AND
when:
  - ansible_facts['distribution'] == "Ubuntu"
  - ansible_facts['distribution_major_version'] | int >= 22
```

### Common tests

```yaml
when: my_var is defined
when: my_var is not defined
when: my_list | length > 0
when: enable_feature | bool          # treat "yes"/"true"/1 as true
when: "'web' in group_names"         # host is in the web group
when: inventory_hostname == "web-01"
```

### Conditionals on registered results

```yaml
- name: Check if config exists
  ansible.builtin.stat:
    path: /etc/myapp.conf
  register: cfg

- name: Create default config
  ansible.builtin.copy:
    dest: /etc/myapp.conf
    content: "defaults=true\n"
  when: not cfg.stat.exists

- name: Run a command and react to the output
  ansible.builtin.command: systemctl is-active nginx
  register: nginx_state
  changed_when: false
  failed_when: false          # don't fail the play when inactive

- name: Start nginx if inactive
  ansible.builtin.service:
    name: nginx
    state: started
  when: nginx_state.stdout != "active"
```

## Loops

### Simple loop

Many package modules accept a list directly, which is faster than looping:

```yaml
- name: Install packages (preferred: one transaction)
  ansible.builtin.apt:
    name: [curl, vim, htop]
    state: present

- name: Loop when the module takes one item at a time
  ansible.builtin.file:
    path: "/srv/{{ item }}"
    state: directory
    mode: "0755"
  loop:
    - app
    - logs
    - backups
```

### Loop over a list of dictionaries

```yaml
- name: Create users
  ansible.builtin.user:
    name: "{{ item.name }}"
    groups: "{{ item.groups }}"
    append: true
    state: present
  loop:
    - { name: "alice", groups: "sudo" }
    - { name: "bob", groups: "dev" }
```

### Loop over a dictionary

```yaml
vars:
  sysctl_settings:
    net.ipv4.ip_forward: 1
    vm.swappiness: 10

tasks:
  - name: Apply sysctl settings
    ansible.posix.sysctl:
      name: "{{ item.key }}"
      value: "{{ item.value }}"
    loop: "{{ sysctl_settings | dict2items }}"
```

### Loop + condition

`when` is evaluated **per item**:

```yaml
- name: Install only the enabled packages
  ansible.builtin.apt:
    name: "{{ item.name }}"
  loop:
    - { name: nginx, enabled: true }
    - { name: apache2, enabled: false }
  when: item.enabled
```

### Loop controls

```yaml
- name: Create users with tidy output
  ansible.builtin.user:
    name: "{{ user.name }}"
  loop: "{{ users }}"
  loop_control:
    loop_var: user          # rename 'item' (needed when nesting loops via include_tasks)
    index_var: idx          # 0-based counter available as {{ idx }}
    label: "{{ user.name }}"   # print only this in output instead of the whole dict
    pause: 2                # seconds between iterations
```

### Retry until a condition is met

```yaml
- name: Wait for the app health endpoint
  ansible.builtin.uri:
    url: http://localhost:8080/health
  register: health
  until: health.status == 200
  retries: 10
  delay: 5
```

> Older syntax such as `with_items`, `with_dict`, and `with_fileglob` still works, but `loop` + filters
> (`dict2items`, `subelements`, `product`) is the modern equivalent. Lookups like
> `loop: "{{ query('fileglob', 'files/*.conf') }}"` cover the rest.
