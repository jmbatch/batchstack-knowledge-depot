# Real-World: nginx Web Server

Install nginx, deploy a templated site, open the firewall, and verify it responds. Uses handlers,
templates, and validation together.

## Layout

```text
playbooks/
├── web.yml
└── templates/
    ├── site.conf.j2
    └── index.html.j2
```

## `playbooks/web.yml`

```yaml
---
- name: Configure nginx web servers
  hosts: web
  become: true
  vars:
    web_server_name: "{{ inventory_hostname }}"
    web_port: 80
    web_root: /var/www/{{ web_server_name }}

  tasks:
    - name: Install nginx and ufw
      ansible.builtin.apt:
        name: [nginx, ufw]
        state: present
        update_cache: true
        cache_valid_time: 3600

    - name: Create web root
      ansible.builtin.file:
        path: "{{ web_root }}"
        state: directory
        owner: www-data
        group: www-data
        mode: "0755"

    - name: Deploy index page
      ansible.builtin.template:
        src: index.html.j2
        dest: "{{ web_root }}/index.html"
        owner: www-data
        group: www-data
        mode: "0644"

    - name: Deploy site config
      ansible.builtin.template:
        src: site.conf.j2
        dest: /etc/nginx/sites-available/{{ web_server_name }}.conf
        mode: "0644"
      notify: Reload nginx

    - name: Enable site
      ansible.builtin.file:
        src: /etc/nginx/sites-available/{{ web_server_name }}.conf
        dest: /etc/nginx/sites-enabled/{{ web_server_name }}.conf
        state: link
      notify: Reload nginx

    - name: Disable the default site
      ansible.builtin.file:
        path: /etc/nginx/sites-enabled/default
        state: absent
      notify: Reload nginx

    - name: Allow SSH before enabling the firewall (don't lock yourself out)
      community.general.ufw:
        rule: allow
        name: OpenSSH

    - name: Allow HTTP
      community.general.ufw:
        rule: allow
        port: "{{ web_port }}"
        proto: tcp

    - name: Enable ufw
      community.general.ufw:
        state: enabled

    - name: Ensure nginx is running
      ansible.builtin.service:
        name: nginx
        state: started
        enabled: true

  handlers:
    - name: Reload nginx
      ansible.builtin.shell: nginx -t && systemctl reload nginx   # validate first, reload only if valid
      changed_when: true

  post_tasks:
    - name: Flush handlers so the check sees the new config
      ansible.builtin.meta: flush_handlers

    - name: Verify the site responds
      ansible.builtin.uri:
        url: "http://{{ ansible_host | default(inventory_hostname) }}:{{ web_port }}/"
        return_content: true
      register: page
      delegate_to: localhost
      become: false
      failed_when: web_server_name not in page.content
```

## `templates/site.conf.j2`

```jinja
# {{ ansible_managed }}
server {
    listen {{ web_port }};
    server_name {{ web_server_name }};
    root {{ web_root }};
    index index.html;

    access_log /var/log/nginx/{{ web_server_name }}.access.log;
    error_log  /var/log/nginx/{{ web_server_name }}.error.log;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

## `templates/index.html.j2`

```jinja
<!doctype html>
<title>{{ web_server_name }}</title>
<h1>{{ web_server_name }}</h1>
<p>{{ ansible_facts['distribution'] }} {{ ansible_facts['distribution_version'] }}, deployed by Ansible</p>
```

## Run

```bash
ansible-galaxy collection install community.general
ansible-playbook -i inventories/lab/hosts.ini playbooks/web.yml --check --diff
ansible-playbook -i inventories/lab/hosts.ini playbooks/web.yml
```

## Next steps

- Add TLS with Let's Encrypt (`certbot --nginx`, or the `community.crypto` modules for a private CA).
- Move this into a `webserver` role ([../03_roles_structure/role_basics.md](../03_roles_structure/role_basics.md)).
- Add a Molecule scenario ([../04_advanced/testing_molecule.md](../04_advanced/testing_molecule.md)).
