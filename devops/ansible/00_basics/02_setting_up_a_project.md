# Setting up an Ansible project

Use the scaffold script in this repo to generate a working project layout, then understand what each piece is for.

## Generate the project

The script lives at [../ansible_project_init.sh](../ansible_project_init.sh).

```bash
# from a clone of this repo
cp devops/ansible/ansible_project_init.sh ~/bin/   # or run it in place

ansible_project_init.sh                # creates ./ansible-lab
ansible_project_init.sh my-ansible     # creates ./my-ansible
ansible_project_init.sh my-ansible --force   # overwrite existing files
ansible_project_init.sh --help
```

## What you get

```text
my-ansible/
├── ansible.cfg                 # project config (inventory path, roles_path, SSH tuning)
├── Makefile                    # make ping | graph | gather | lint | site | web | patch | bootstrap
├── README.md
├── requirements.yml            # collections to install with ansible-galaxy
├── inventories/
│   └── lab/
│       ├── hosts.ini           # groups: [debian], [web]
│       ├── group_vars/
│       │   ├── all.yml         # vars for every host
│       │   ├── debian.yml
│       │   └── web.yml
│       └── host_vars/
│           └── voip-staging-01.yml
├── playbooks/
│   ├── bootstrap_ssh.yml       # push your public key + ensure python3
│   ├── site.yml                # baseline: common + ssh_hardening + apt_patching
│   └── web.yml
└── roles/
    ├── common/                 # base packages, timezone, MOTD
    ├── ssh_hardening/          # templated sshd_config (validated before install)
    └── apt_patching/           # dist-upgrade, unattended-upgrades, reboot if required
```

## First run

```bash
cd my-ansible
python3 -m venv .venv && source .venv/bin/activate
pip install --upgrade pip ansible ansible-lint
ansible-galaxy collection install -r requirements.yml

# edit inventories/lab/hosts.ini with your real hosts/IPs, then:
make graph        # show the inventory tree
make bootstrap    # first contact: push your SSH key (add -k/-K flags if password auth is needed)
make ping
make site         # apply the baseline
```

> **Careful with `ssh_hardening`:** it sets `PasswordAuthentication no` and `PermitRootLogin no`.
> Confirm key-based login works (`make ping`) **before** running `make site`, or you can lock yourself out.

## Why this layout

- **Inventories per environment** (`inventories/lab`, `inventories/prod`) keep vars and hosts separate; switch with `-i`.
- **`group_vars/` and `host_vars/` next to the inventory** are auto-loaded. No `vars_files` needed.
- **Roles** keep playbooks short: playbooks say *which* hosts get *which* roles, and roles say *how*.
- **`requirements.yml`** makes collection dependencies reproducible.

See [../03_roles_structure/role_basics.md](../03_roles_structure/role_basics.md) and
[../03_roles_structure/role_best_practices.md](../03_roles_structure/role_best_practices.md).
