# Handlers Cheat Sheet

Run an action (usually a restart or reload) only when something actually changed.

## What are handlers?

- Special tasks triggered by `notify`.
- Run only if the notifying task reports **changed**.
- Run **once**, no matter how many tasks notify them.
- Run at the **end of each section** of a play (`pre_tasks`, `roles`/`tasks`, `post_tasks`), or
  earlier if you flush them (see below). They don't wait for the end of the whole playbook.
- Run in the order they're **defined** in `handlers:`, not the order they were notified.

---

## Example

```yaml
- name: Configure nginx
  hosts: web
  become: true
  tasks:
    - name: Install nginx
      ansible.builtin.apt:
        name: nginx
        state: present

    - name: Deploy site config
      ansible.builtin.template:
        src: site.conf.j2
        dest: /etc/nginx/sites-available/default
        mode: "0644"
      notify: Reload nginx

  handlers:
    - name: Reload nginx
      ansible.builtin.service:
        name: nginx
        state: reloaded
```

## Multiple notifications

- Multiple tasks can notify the same handler. It still runs once.
- One task can notify several handlers:

```yaml
notify:
  - Validate nginx config
  - Reload nginx
```

## `listen`: notify a topic instead of a name

```yaml
handlers:
  - name: Restart php-fpm
    ansible.builtin.service: { name: php8.2-fpm, state: restarted }
    listen: restart web stack

  - name: Restart nginx
    ansible.builtin.service: { name: nginx, state: restarted }
    listen: restart web stack

tasks:
  - name: Update shared config
    ansible.builtin.template: { src: app.ini.j2, dest: /etc/app.ini }
    notify: restart web stack     # triggers both handlers
```

## Run handlers immediately

```yaml
- name: Deploy config
  ansible.builtin.template: { src: app.conf.j2, dest: /etc/app.conf }
  notify: Restart app

- name: Run any pending handlers now
  ansible.builtin.meta: flush_handlers

- name: This task needs the restarted service
  ansible.builtin.uri: { url: http://localhost:8080/health }
```

## Gotchas

- If a later task **fails**, pending handlers are skipped for that host. Use `--force-handlers`
  (or `force_handlers: true` in the play) to run them anyway.
- Handler names must be unique across the play, including handlers from roles.
- In roles, handlers live in `roles/<role>/handlers/main.yml`.

## Common use cases

- Restarting or reloading services after config changes
- Reloading firewalls after rule changes
- Running `systemctl daemon-reload` after unit file changes
- Rebuilding caches (e.g. `update-ca-certificates`) after adding files
