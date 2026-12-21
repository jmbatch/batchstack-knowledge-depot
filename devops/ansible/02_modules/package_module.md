# Package Modules: package, apt, dnf, apt_repository / deb822_repository

Install, remove, and upgrade software, and manage repositories.

| Module | When to use |
| --- | --- |
| `ansible.builtin.package` | Distro-agnostic install/remove (delegates to apt, dnf, ...) |
| `ansible.builtin.apt` | Debian/Ubuntu: cache, upgrades, `.deb` files |
| `ansible.builtin.dnf` | RHEL 8+/Fedora |
| `ansible.builtin.deb822_repository` | Add apt repos in modern `.sources` format (ansible-core 2.15+) |
| `ansible.builtin.apt_repository` | Add apt repos in legacy one-line format |
| `ansible.builtin.pip` | Python packages (into a virtualenv!) |

## package (portable)

```yaml
- name: Install common tools on any distro
  ansible.builtin.package:
    name: [curl, git, htop]
    state: present
```

Package **names** still differ between distros (`apache2` vs `httpd`), so map them with vars when needed.

## apt

```yaml
- name: Install packages (update cache if older than 1h)
  ansible.builtin.apt:
    name: [nginx, curl]
    state: present
    update_cache: true
    cache_valid_time: 3600

- name: Install a specific version
  ansible.builtin.apt:
    name: nginx=1.22.*
    state: present

- name: Remove and purge config
  ansible.builtin.apt:
    name: apache2
    state: absent
    purge: true

- name: Upgrade everything (like apt full-upgrade)
  ansible.builtin.apt:
    upgrade: dist          # yes|safe|full|dist
    update_cache: true
    autoremove: true

- name: Install a .deb from a URL or path
  ansible.builtin.apt:
    deb: https://example.com/tool_1.2.3_amd64.deb

- name: Install without recommended packages
  ansible.builtin.apt:
    name: python3-pip
    install_recommends: false
```

`state` values: `present`, `absent`, `latest` (upgrade if newer), `fixed` (fix broken deps), `build-dep`.

## dnf

```yaml
- name: Install packages on RHEL/Fedora
  ansible.builtin.dnf:
    name: [httpd, mod_ssl]
    state: present

- name: Upgrade everything
  ansible.builtin.dnf:
    name: "*"
    state: latest

- name: Security updates only
  ansible.builtin.dnf:
    name: "*"
    state: latest
    security: true
```

## Adding an apt repository (modern deb822 style)

```yaml
- name: Add Docker's apt repo
  ansible.builtin.deb822_repository:
    name: docker
    types: [deb]
    uris: https://download.docker.com/linux/debian
    suites: ["{{ ansible_facts['distribution_release'] }}"]
    components: [stable]
    signed_by: https://download.docker.com/linux/debian/gpg   # URL, path, or inline key
    architectures: [amd64]

- name: Refresh cache after adding the repo
  ansible.builtin.apt:
    update_cache: true
```

> `apt_key` is deprecated (it uses the global trusted keyring). Use `deb822_repository` with
> `signed_by`, or download the key to `/etc/apt/keyrings/` with `get_url` and reference it.

## Hold / unhold a package

```yaml
- name: Hold the kernel at its current version
  ansible.builtin.dpkg_selections:
    name: linux-image-amd64
    selection: hold
```

## pip (into a venv)

```yaml
- name: Install Python deps for an app
  ansible.builtin.pip:
    name: [requests, flask]
    virtualenv: /opt/myapp/venv
    virtualenv_command: python3 -m venv
```
