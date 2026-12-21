# template Module

Render a Jinja2 template on the control node and copy the result to managed hosts.
See [../99_references/jinja2_cheats.md](../99_references/jinja2_cheats.md) for syntax.

## Basic usage

```yaml
- name: Deploy nginx site
  ansible.builtin.template:
    src: site.conf.j2              # looked up in the role's templates/ (or next to the playbook)
    dest: /etc/nginx/sites-available/default
    owner: root
    group: root
    mode: "0644"
    backup: true
  notify: Reload nginx

- name: Deploy sshd_config, refusing to install a broken one
  ansible.builtin.template:
    src: sshd_config.j2
    dest: /etc/ssh/sshd_config
    mode: "0600"
    validate: /usr/sbin/sshd -t -f %s
  notify: Restart ssh
```

> `validate` runs against a temp file **before** it replaces `dest`. `%s` is the temp path. It only
> works for files that can be checked standalone (sshd_config, sudoers, a full nginx.conf). A site
> snippet that's `include`d by a parent config can't be validated alone. Instead, run `nginx -t` in
> the handler before reloading.

## Example template

`templates/site.conf.j2`:

```jinja
# {{ ansible_managed }}
server {
    listen {{ listen_port | default(80) }};
    server_name {{ server_name | default(inventory_hostname) }};

    root {{ web_root }};

{% for loc in extra_locations | default([]) %}
    location {{ loc.path }} {
        proxy_pass {{ loc.backend }};
    }
{% endfor %}

{% if enable_gzip | default(true) %}
    gzip on;
{% endif %}
}
```

Variables:

```yaml
listen_port: 8080
web_root: /var/www/html
extra_locations:
  - { path: /api/, backend: "http://127.0.0.1:9000" }
```

## Useful options

| Option | Purpose |
| --- | --- |
| `backup: true` | Keep a timestamped copy of the replaced file |
| `validate:` | Command to check the rendered file before installing it |
| `force: false` | Only create the file if it doesn't exist (don't overwrite) |
| `trim_blocks` / `lstrip_blocks` | Whitespace control (`trim_blocks` is on by default) |
| `newline_sequence: '\r\n'` | For Windows-style line endings |

## Whitespace control

```jinja
{%- for host in groups['web'] %}     {# '-' strips whitespace before the tag #}
server {{ hostvars[host]['ansible_host'] }}:80;
{%- endfor %}
```

Or set it per template with a header line: `#jinja2: lstrip_blocks: True, trim_blocks: True`.

## Templating a whole directory

```yaml
- name: Render every template in templates/conf.d/
  ansible.builtin.template:
    src: "{{ item }}"
    dest: "/etc/myapp/conf.d/{{ item | basename | regex_replace('\\.j2$', '') }}"
    mode: "0644"
  loop: "{{ query('fileglob', role_path + '/templates/conf.d/*.j2') }}"
```

## Preview changes

```bash
ansible-playbook site.yml --check --diff --tags nginx
```
