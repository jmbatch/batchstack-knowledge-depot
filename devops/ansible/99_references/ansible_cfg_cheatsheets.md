# ansible.cfg Cheat Sheet

Settings worth knowing, where Ansible finds the file, and how to inspect the effective config.

## Lookup order (first match wins; files are NOT merged)

1. `ANSIBLE_CONFIG` environment variable
2. `./ansible.cfg` (current directory; ignored if the directory is world-writable)
3. `~/.ansible.cfg`
4. `/etc/ansible/ansible.cfg`

Every setting can also be set by an env var, e.g. `ANSIBLE_HOST_KEY_CHECKING=False`.

```bash
ansible --version                        # shows "config file = ..."
ansible-config dump --only-changed       # effective non-default settings
ansible-config list                      # all settings, env var names, docs
ansible-config init --disabled > ansible.cfg.sample   # full commented template
```

## A solid project config

```ini
[defaults]
inventory            = inventories/lab/hosts.ini
roles_path           = roles:galaxy_roles
collections_path     = collections
remote_user          = admin
forks                = 20
timeout              = 30
interpreter_python   = auto_silent
retry_files_enabled  = False
# Human-readable output (ansible-core 2.13+; replaces stdout_callback = yaml)
callback_result_format = yaml
callbacks_enabled    = ansible.posix.profile_tasks, ansible.posix.timer
# Fact caching
gathering            = smart
fact_caching         = jsonfile
fact_caching_connection = .facts
fact_caching_timeout = 86400
# Vault
# vault_password_file = ~/.ansible/vault_pass.txt
# Lab only (MITM risk): skip SSH host key verification
# host_key_checking  = False

[privilege_escalation]
become        = False
become_method = sudo
# become_ask_pass = True

[ssh_connection]
pipelining = True       # big speedup; requires 'Defaults !requiretty' in sudoers (default on modern distros)
ssh_args   = -o ControlMaster=auto -o ControlPersist=60s -o ServerAliveInterval=30
# control_path_dir = ~/.ansible/cp
```

## Setting reference

| Section | Key | What it does |
| --- | --- | --- |
| defaults | `inventory` | Default inventory path(s), comma-separated |
| defaults | `remote_user` | Default SSH user |
| defaults | `forks` | Parallel hosts (default 5) |
| defaults | `timeout` | SSH connection timeout (s) |
| defaults | `host_key_checking` | Verify SSH host keys (keep `True` outside labs) |
| defaults | `interpreter_python` | `auto_silent` suppresses interpreter discovery warnings |
| defaults | `callback_result_format` | `yaml` or `json` output for the default callback |
| defaults | `callbacks_enabled` | Extra callbacks (`profile_tasks`, `timer`) |
| defaults | `gathering` | `implicit`, `explicit`, `smart` (use cache) |
| defaults | `fact_caching` | `memory`, `jsonfile`, `redis`, ... |
| defaults | `roles_path` / `collections_path` | Where to find/install roles and collections |
| defaults | `vault_password_file` | File or script that supplies the vault password |
| defaults | `deprecation_warnings` | Leave `True`. Warnings tell you what breaks on upgrade |
| defaults | `nocows` | `1` to disable cowsay output if cowsay is installed |
| privilege_escalation | `become` / `become_method` / `become_user` | Defaults for privilege escalation |
| ssh_connection | `pipelining` | Fewer SSH round-trips per task |
| ssh_connection | `ssh_args` | ControlPersist for connection reuse |

> `stdout_callback = yaml` relied on the `community.general.yaml` callback, which has been removed
> from recent community.general releases. Use `callback_result_format = yaml` instead.
