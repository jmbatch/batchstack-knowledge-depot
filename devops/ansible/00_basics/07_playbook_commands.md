# Playbook and Inventory Commands

The commands you'll run around playbooks: executing, previewing, limiting, debugging, and inspecting inventory.

## Running playbooks

```bash
# Run a playbook
ansible-playbook -i hosts.ini site.yml

# Syntax check only (no connection to hosts)
ansible-playbook -i hosts.ini site.yml --syntax-check

# Dry run: show what would change (modules that support check mode)
ansible-playbook -i hosts.ini site.yml --check --diff

# List what would run without running it
ansible-playbook -i hosts.ini site.yml --list-hosts
ansible-playbook -i hosts.ini site.yml --list-tasks
ansible-playbook -i hosts.ini site.yml --list-tags
```

## Limiting scope

```bash
# Only some hosts/groups (pattern syntax, same as ad-hoc)
ansible-playbook -i hosts.ini site.yml --limit web-01
ansible-playbook -i hosts.ini site.yml --limit 'web:!web-03'

# Only tasks with certain tags / skip tags
ansible-playbook -i hosts.ini site.yml --tags patch
ansible-playbook -i hosts.ini site.yml --skip-tags reboot

# Start at a specific task / confirm each task
ansible-playbook -i hosts.ini site.yml --start-at-task "Install nginx"
ansible-playbook -i hosts.ini site.yml --step
```

## Variables and credentials

```bash
# Extra vars (highest precedence)
ansible-playbook -i hosts.ini site.yml -e "app_version=1.4.2"
ansible-playbook -i hosts.ini site.yml -e @vars/override.yml

# Prompt for SSH password / sudo password
ansible-playbook -i hosts.ini site.yml -k -K

# Vault-encrypted vars
ansible-playbook -i hosts.ini site.yml --ask-vault-pass
ansible-playbook -i hosts.ini site.yml --vault-password-file ~/.vault_pass.txt
```

## Debugging

```bash
# Verbosity: -v (task results) ... -vvvv (connection debugging)
ansible-playbook -i hosts.ini site.yml -vvv

# Retry only the hosts that failed last time
ansible-playbook -i hosts.ini site.yml --limit @site.retry   # requires retry_files_enabled = True

# Increase parallelism
ansible-playbook -i hosts.ini site.yml -f 20
```

## Inventory inspection

```bash
# Display your inventory in JSON format
ansible-inventory -i hosts.ini --list

# Display it in YAML format
ansible-inventory -i hosts.ini --list -y

# Tree view of groups and hosts
ansible-inventory -i hosts.ini --graph
ansible-inventory -i hosts.ini --graph --vars   # include variables

# Everything Ansible knows about one host (merged vars)
ansible-inventory -i hosts.ini --host hostname
```

## Config inspection

```bash
ansible --version                       # versions + which config file is in use
ansible-config dump --only-changed      # non-default settings
ansible-config list | less              # every setting with docs
```
