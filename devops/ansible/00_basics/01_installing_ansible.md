# Installing Ansible

Install Ansible on the **control node** (the machine you run `ansible` from). Managed nodes need only
SSH and Python 3, no Ansible install.

> **`ansible` vs `ansible-core`:** `ansible-core` is the engine plus `ansible.builtin` modules.
> The `ansible` package is `ansible-core` **plus** a curated bundle of collections
> (`community.general`, `community.docker`, `ansible.posix`, ...). Install `ansible` unless you
> want to manage collections yourself with `ansible-galaxy`.

Pick **one** method:

| Method | Best for | Version freshness |
| --- | --- | --- |
| [pipx](#install-via-pipx-recommended-for-workstations) | Workstations | Latest |
| [pip in a venv](#install-via-pip-in-a-virtualenv) | Per-project pinning | Latest / pinned |
| [Debian backports](#debian-backports) | Debian servers, apt-managed | Newer than stable |
| [Ubuntu PPA](#ubuntu-ppa) | Ubuntu | Latest |
| [RHEL family](#rhel--rocky--alma) / [Fedora](#fedora) | RPM distros | Distro-dependent |

## Install via pipx (recommended for workstations)

```bash
sudo apt install -y pipx        # Debian 12+/Ubuntu 23.04+; avoids the "externally-managed-environment" pip error
pipx ensurepath                 # then open a new shell

pipx install --include-deps ansible
pipx inject ansible ansible-lint   # optional: add tools into the same venv

ansible --version
```

## Install via pip in a virtualenv

```bash
python3 -m venv ~/.venvs/ansible
source ~/.venvs/ansible/bin/activate
pip install --upgrade pip
pip install ansible            # or pin: pip install 'ansible==11.*'
ansible --version
```

> Don't run `pip install` against the system Python on Debian 12+/Ubuntu 23.04+. PEP 668 blocks it
> (`error: externally-managed-environment`). Use a venv or pipx.

## Debian (backports)

Debian stable's `ansible` package is usually a few releases behind. Backports carry newer builds.
Replace `bookworm` with your codename (`trixie` for Debian 13): `. /etc/os-release && echo $VERSION_CODENAME`.

```bash
CODENAME=$(. /etc/os-release && echo "$VERSION_CODENAME")
echo "deb http://deb.debian.org/debian ${CODENAME}-backports main" \
  | sudo tee /etc/apt/sources.list.d/backports.list
sudo apt update
sudo apt install -y -t "${CODENAME}-backports" ansible   # or ansible-core
```

### Pin Ansible to backports

Backports have priority **100** by default, so `apt upgrade` won't move you to newer backport
versions unless you pin them. Create `/etc/apt/preferences.d/ansible-backports.pref`
(this is an apt preferences file, not YAML):

```text
Package: ansible ansible-core
Pin: release a=bookworm-backports
Pin-Priority: 990
```

- `Package:` applies only to `ansible` and `ansible-core`
- `Pin:` targets the backports archive (`a=` = archive/suite name)
- `Pin-Priority: 990` beats the default 500 of the main archive, so apt prefers backports

Verify what apt will pick:

```bash
apt policy ansible
```

See also [99_references/upgrade_to_backport.md](../99_references/upgrade_to_backport.md).

## Ubuntu (PPA)

```bash
sudo apt update
sudo apt install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible
ansible --version
```

## RHEL / Rocky / Alma

On RHEL 8+/9+, `ansible-core` is in the **AppStream** repo. The full `ansible` bundle comes from EPEL.

```bash
# ansible-core only (no EPEL needed)
sudo dnf install -y ansible-core

# full bundle (Rocky/Alma: epel-release; RHEL: enable CodeReady Builder + install the EPEL rpm)
sudo dnf install -y epel-release
sudo dnf install -y ansible
ansible --version
```

## Fedora

```bash
sudo dnf install -y ansible
ansible --version
```

## Sanity check after install

```bash
echo "localhost ansible_connection=local" > hosts.ini
ansible -i hosts.ini all -m ping
# localhost | SUCCESS => { "changed": false, "ping": "pong" }
```

## Common post-install steps

Prefer a **per-project** `ansible.cfg` (in the directory you run Ansible from) over editing
`/etc/ansible/ansible.cfg`. Ansible uses the first config it finds in this order:
`$ANSIBLE_CONFIG` → `./ansible.cfg` → `~/.ansible.cfg` → `/etc/ansible/ansible.cfg`.

```bash
cat > ansible.cfg <<'EOF'
[defaults]
inventory = ./hosts.ini
retry_files_enabled = False
# host_key_checking = False   # lab only: disables SSH host key verification (MITM risk)
EOF

ansible-config dump --only-changed   # show settings that differ from defaults
```

Generate a fully commented sample config: `ansible-config init --disabled > ansible.cfg.sample`.
See [99_references/ansible_cfg_cheatsheets.md](../99_references/ansible_cfg_cheatsheets.md).
