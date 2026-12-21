# Ansible Galaxy: Roles and Collections

Install community roles and collections, and pin them with `requirements.yml`.

- **Roles**: a single unit of automation (`geerlingguy.docker`).
- **Collections**: a distributable bundle of modules, plugins, roles, and playbooks
  (`community.general`, `ansible.posix`). Modern content ships as collections.

Browse: <https://galaxy.ansible.com>

## Collections

```bash
ansible-galaxy collection install community.general
ansible-galaxy collection install community.docker:>=3.10.0   # version constraint
ansible-galaxy collection list                                # what's installed and where
ansible-galaxy collection install community.general --upgrade
```

Use them by fully qualified collection name (FQCN):

```yaml
- name: Set timezone
  community.general.timezone:
    name: UTC
```

## Roles

```bash
ansible-galaxy role install geerlingguy.docker
ansible-galaxy role install geerlingguy.docker,7.4.1     # pin a version
ansible-galaxy role list
ansible-galaxy role remove geerlingguy.docker
```

## requirements.yml (do this for every project)

```yaml
---
collections:
  - name: community.general
    version: ">=9.0.0"
  - name: ansible.posix
  - name: community.docker
  # from git
  - name: https://github.com/example/my_collection.git
    type: git
    version: main

roles:
  - name: geerlingguy.docker
    version: "7.4.1"
  - name: my_internal_role
    src: git+https://github.com/example/ansible-role-internal.git
    version: v1.2.0
```

Install everything:

```bash
ansible-galaxy install -r requirements.yml              # roles AND collections
ansible-galaxy collection install -r requirements.yml   # collections only
ansible-galaxy role install -r requirements.yml         # roles only
```

## Install into the project (not your home dir)

```ini
# ansible.cfg
[defaults]
roles_path = ./roles:./galaxy_roles
collections_path = ./collections
```

Then add `galaxy_roles/` and `collections/` to `.gitignore` and install them in CI with `ansible-galaxy install -r requirements.yml`.

## Create your own

```bash
ansible-galaxy role init my_role
ansible-galaxy collection init mynamespace.mycollection
```

## Vetting community content

- Prefer content from well-known namespaces and with recent releases.
- Read the role's `defaults/main.yml`. That's its API.
- Pin versions, because unpinned installs change under you.
