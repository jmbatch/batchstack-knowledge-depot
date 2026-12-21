#!/usr/bin/env bash
# ansible_project_init.sh: scaffold a starter Ansible project.
#
# Creates ansible.cfg, a lab inventory with group/host vars, three roles
# (common, ssh_hardening, apt_patching), example playbooks, requirements.yml,
# a Makefile, and a README.
#
# Usage: ./ansible_project_init.sh [PROJECT_NAME] [--force]
set -euo pipefail

PROJECT_NAME="ansible-lab"
FORCE=0

usage() {
  cat <<USAGE
Usage: $(basename "$0") [PROJECT_NAME] [--force]

Creates an Ansible starter project with roles for common, ssh_hardening and
apt_patching, plus inventories/lab, example playbooks, and a Makefile.

Options:
  --force     Overwrite files that already exist
  -h, --help  Show this help

Examples:
  $(basename "$0")                 # creates ./ansible-lab
  $(basename "$0") my-ansible      # creates ./my-ansible
  $(basename "$0") my-ansible --force
USAGE
}

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "Unknown option: $arg" >&2; usage >&2; exit 1 ;;
    *) PROJECT_NAME="$arg" ;;
  esac
done

ROOT="$PWD/$PROJECT_NAME"

# write_file <path>: writes stdin to <path> unless it exists (and --force not given).
write_file() {
  local path="$1"
  if [[ -e "$path" && $FORCE -ne 1 ]]; then
    echo "skip:  $path (exists; use --force to overwrite)"
    cat > /dev/null   # drain stdin
    return 0
  fi
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  echo "write: $path"
}

ensure_dir() {
  mkdir -p "$@"
  for d in "$@"; do echo "mkdir: $d"; done
}

# ---- Directory tree ---------------------------------------------------------
ensure_dir \
  "$ROOT/inventories/lab/group_vars" \
  "$ROOT/inventories/lab/host_vars" \
  "$ROOT"/roles/common/{defaults,tasks,handlers} \
  "$ROOT"/roles/ssh_hardening/{defaults,tasks,templates,handlers} \
  "$ROOT"/roles/apt_patching/{defaults,tasks} \
  "$ROOT/playbooks"

# ---- Config -----------------------------------------------------------------
write_file "$ROOT/ansible.cfg" <<'EOF'
[defaults]
inventory = inventories/lab/hosts.ini
roles_path = roles
collections_path = collections
retry_files_enabled = False
forks = 20
timeout = 30
gathering = smart
fact_caching = jsonfile
fact_caching_connection = .facts
fact_caching_timeout = 86400
interpreter_python = auto_silent
# Human-readable task output (ansible-core 2.13+)
callback_result_format = yaml
# Lab convenience only: disables SSH host key verification (MITM risk)
host_key_checking = False

[ssh_connection]
pipelining = True
ssh_args = -o ControlMaster=auto -o ControlPersist=60s -o ServerAliveInterval=30
EOF

write_file "$ROOT/.gitignore" <<'EOF'
.facts/
.venv/
collections/
*.retry
*.vault_pass*
EOF

# ---- Inventory --------------------------------------------------------------
write_file "$ROOT/inventories/lab/hosts.ini" <<'EOF'
# Replace the example IPs (192.0.2.0/24 is a documentation range) with your hosts.
[debian]
voip-staging-01 ansible_host=192.0.2.21
voip-staging-02 ansible_host=192.0.2.22

[web]
web-01 ansible_host=192.0.2.31

[all:vars]
ansible_user=admin
ansible_become=true
ansible_become_method=sudo
EOF

write_file "$ROOT/inventories/lab/group_vars/all.yml" <<'EOF'
---
# Lab-wide variables
timezone: "UTC"
packages_common:
  - curl
  - wget
  - vim
  - htop
EOF

write_file "$ROOT/inventories/lab/group_vars/debian.yml" <<'EOF'
---
apt_update_cache_valid_time: 3600   # seconds
security_autoupgrade: true
EOF

write_file "$ROOT/inventories/lab/group_vars/web.yml" <<'EOF'
---
packages_web:
  - nginx
  - unzip
EOF

write_file "$ROOT/inventories/lab/host_vars/voip-staging-01.yml" <<'EOF'
---
notes: "first staging host, safe to test patches mid-day"
EOF

# ---- Role: common -----------------------------------------------------------
write_file "$ROOT/roles/common/defaults/main.yml" <<'EOF'
---
common_motd: "Managed by Ansible - lab environment"
EOF

write_file "$ROOT/roles/common/tasks/main.yml" <<'EOF'
---
- name: Ensure base packages are present
  ansible.builtin.package:
    name: "{{ packages_common | default([]) }}"
    state: present
  tags: [base]

- name: Set timezone
  community.general.timezone:
    name: "{{ timezone }}"
  when: timezone is defined
  tags: [base]

- name: Configure MOTD
  ansible.builtin.copy:
    dest: /etc/motd
    content: "{{ common_motd }}\n"
    owner: root
    group: root
    mode: "0644"
  tags: [base]
EOF

write_file "$ROOT/roles/common/handlers/main.yml" <<'EOF'
---
# placeholder for future service restarts
[]
EOF

# ---- Role: ssh_hardening ----------------------------------------------------
write_file "$ROOT/roles/ssh_hardening/defaults/main.yml" <<'EOF'
---
sshd_port: 22
permit_root_login: "no"
password_authentication: "no"
EOF

write_file "$ROOT/roles/ssh_hardening/tasks/main.yml" <<'EOF'
---
- name: Deploy hardened sshd_config (validated before install)
  ansible.builtin.template:
    src: sshd_config.j2
    dest: /etc/ssh/sshd_config
    owner: root
    group: root
    mode: "0600"
    backup: true
    validate: /usr/sbin/sshd -t -f %s
  notify: Restart ssh
  tags: [ssh]
EOF

write_file "$ROOT/roles/ssh_hardening/templates/sshd_config.j2" <<'EOF'
# {{ ansible_managed }}
Include /etc/ssh/sshd_config.d/*.conf

Port {{ sshd_port }}
PermitRootLogin {{ permit_root_login }}
PasswordAuthentication {{ password_authentication }}
PubkeyAuthentication yes
KbdInteractiveAuthentication no
UsePAM yes
X11Forwarding no
AllowAgentForwarding yes
ClientAliveInterval 300
ClientAliveCountMax 2
AcceptEnv LANG LC_*
Subsystem sftp /usr/lib/openssh/sftp-server
EOF

write_file "$ROOT/roles/ssh_hardening/handlers/main.yml" <<'EOF'
---
- name: Restart ssh
  ansible.builtin.service:
    name: ssh
    state: restarted
EOF

# ---- Role: apt_patching -----------------------------------------------------
write_file "$ROOT/roles/apt_patching/defaults/main.yml" <<'EOF'
---
reboot_if_required: true
EOF

write_file "$ROOT/roles/apt_patching/tasks/main.yml" <<'EOF'
---
- name: Update apt cache
  ansible.builtin.apt:
    update_cache: true
    cache_valid_time: "{{ apt_update_cache_valid_time | default(0) }}"
  tags: [patch]

- name: Upgrade all packages
  ansible.builtin.apt:
    upgrade: dist
    autoremove: true
  tags: [patch]

- name: Install unattended-upgrades for security updates
  ansible.builtin.apt:
    name: unattended-upgrades
    state: present
  when: security_autoupgrade | default(false)
  tags: [patch]

- name: Enable periodic unattended upgrades
  ansible.builtin.copy:
    dest: /etc/apt/apt.conf.d/20auto-upgrades
    content: |
      APT::Periodic::Update-Package-Lists "1";
      APT::Periodic::Unattended-Upgrade "1";
    mode: "0644"
  when: security_autoupgrade | default(false)
  tags: [patch]

- name: Check if reboot required
  ansible.builtin.stat:
    path: /var/run/reboot-required
  register: reboot_required
  tags: [patch]

- name: Reboot if required
  ansible.builtin.reboot:
    msg: "Rebooting after kernel/security updates"
    reboot_timeout: 900
  when: reboot_if_required and reboot_required.stat.exists
  tags: [patch]
EOF

# ---- Playbooks --------------------------------------------------------------
write_file "$ROOT/playbooks/bootstrap_ssh.yml" <<'EOF'
---
# First contact with fresh hosts. If they only allow password login, run:
#   ansible-playbook playbooks/bootstrap_ssh.yml -k -K
- name: Bootstrap SSH access and Python
  hosts: all
  gather_facts: false
  become: true
  vars:
    public_key_path: "~/.ssh/id_ed25519.pub"
  tasks:
    - name: Ensure python3 exists (raw works without Python on the target)
      ansible.builtin.raw: test -e /usr/bin/python3 || (apt-get update && apt-get install -y python3)
      register: py
      changed_when: "'Setting up python3' in py.stdout"

    - name: Authorize the control node's public key
      ansible.posix.authorized_key:
        user: "{{ ansible_user | default('admin') }}"
        key: "{{ lookup('ansible.builtin.file', public_key_path) }}"
        state: present
EOF

write_file "$ROOT/playbooks/site.yml" <<'EOF'
---
- name: Baseline all Debian hosts
  hosts: debian
  become: true
  gather_facts: true
  roles:
    - role: common
    - role: ssh_hardening
    - role: apt_patching
EOF

write_file "$ROOT/playbooks/web.yml" <<'EOF'
---
- name: Build web nodes
  hosts: web
  become: true
  roles:
    - role: common
  tasks:
    - name: Install web packages
      ansible.builtin.package:
        name: "{{ packages_web }}"
        state: present
      tags: [web]
EOF

# ---- Project files ----------------------------------------------------------
write_file "$ROOT/requirements.yml" <<'EOF'
---
collections:
  - name: community.general
  - name: ansible.posix
roles: []
EOF

# Makefile recipes must be indented with TABs (kept literal below).
write_file "$ROOT/Makefile" <<'EOF'
.PHONY: deps ping graph gather lint site web patch bootstrap check

inventory ?= inventories/lab/hosts.ini

deps:
	ansible-galaxy collection install -r requirements.yml

ping:
	ansible all -m ping -i $(inventory)

graph:
	ansible-inventory -i $(inventory) --graph

gather:
	ansible all -m setup -a 'filter=ansible_distribution*' -i $(inventory)

lint:
	ansible-lint

check:
	ansible-playbook -i $(inventory) playbooks/site.yml --check --diff

site:
	ansible-playbook -i $(inventory) playbooks/site.yml

web:
	ansible-playbook -i $(inventory) playbooks/web.yml

patch:
	ansible-playbook -i $(inventory) playbooks/site.yml -t patch

bootstrap:
	ansible-playbook -i $(inventory) playbooks/bootstrap_ssh.yml
EOF

write_file "$ROOT/README.md" <<'EOF'
# Ansible Lab

Starter Ansible project for Debian-family labs:

- Roles: `common`, `ssh_hardening`, `apt_patching`
- Inventory: `inventories/lab`
- Playbooks: `site.yml`, `web.yml`, `bootstrap_ssh.yml`

## Quickstart

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install --upgrade pip ansible ansible-lint
make deps        # install collections from requirements.yml
make graph       # check the inventory
make bootstrap   # push your SSH key (add -k -K via ansible-playbook if password auth is needed)
make ping
make check       # dry run with diffs
make site
```

`ssh_hardening` disables password and root SSH logins. Confirm key-based login works first.
EOF

echo
echo "Done. Project created at: $ROOT"
echo "Next:"
echo "  cd \"$PROJECT_NAME\""
echo "  python3 -m venv .venv && source .venv/bin/activate && pip install --upgrade pip ansible ansible-lint"
echo "  make deps && make graph && make ping"
