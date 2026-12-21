# Ad-hoc Commands

One-off tasks without writing a playbook.

- Syntax: `ansible <host-pattern> -i <inventory> -m <module> -a "<module arguments>" [options]`
- `-m` defaults to `command` if omitted: `ansible all -a "uptime"`.
- Add `-b` / `--become` for root and `-K` / `--ask-become-pass` if sudo needs a password.
- Add `--check` (dry run) and `--diff` to preview changes for modules that support it.

> **`command` vs `shell`:** `command` runs the program directly (no pipes, redirects, `$VARS`, or `*`
> globs) and is safer. Use `shell` only when you need shell features.

## Examples

```bash
# Ping all hosts (Ansible's connectivity + Python check, not ICMP)
ansible all -i hosts.ini -m ping

# Gather facts about your hosts
ansible all -i hosts.ini -m setup
ansible all -i hosts.ini -m setup -a "filter=ansible_distribution*"

# Run a command
ansible all -i hosts.ini -a "uptime"

# Shell features (pipes) need the shell module
ansible all -i hosts.ini -m shell -a "df -h | grep -v tmpfs"

# List users on all hosts
ansible all -i hosts.ini -a "cat /etc/passwd"

# Memory usage across all hosts
ansible all -i hosts.ini -a "free -m"

# Run on a specific group
ansible webservers -i hosts.ini -m ping

# Run on a single host
ansible myserver -i hosts.ini -a "hostname"

# Patterns: union, intersection, exclusion
ansible 'web:db' -i hosts.ini -m ping         # web OR db
ansible 'web:&prod' -i hosts.ini -m ping      # in web AND prod
ansible 'all:!db' -i hosts.ini -m ping        # everything except db

# Run against 5 hosts at a time
ansible all -i hosts.ini -a "uptime" -f 5
```

## File operations

```bash
# Copy a file from the control node to hosts
ansible all -i hosts.ini -b -m copy -a "src=/path/to/source dest=/path/to/destination mode=0644"

# Dry run first (shows what would change)
ansible all -i hosts.ini -b -m copy -a "src=/path/to/source dest=/path/to/destination" --check --diff

# Fetch a file from hosts to the control node (saved under dest/<hostname>/<path>)
ansible all -i hosts.ini -m fetch -a "src=/remote/path dest=/local/path"

# Create a directory
ansible all -i hosts.ini -b -m file -a "path=/path/to/directory state=directory mode=0755"

# Remove a file or directory
ansible all -i hosts.ini -b -m file -a "path=/path/to/file state=absent"

# Create a symbolic link
ansible all -i hosts.ini -b -m file -a "src=/path/to/source dest=/path/to/symlink state=link"
```

## Users and groups (user module)

```bash
# Create a user (password must already be hashed, e.g. from: mkpasswd -m sha-512)
ansible all -i hosts.ini -b -K -m user -a "name=username password='<hashed_password>' state=present"

# Remove a user and delete home directory and mail spool
ansible all -i hosts.ini -b -m user -a "name=username state=absent remove=yes"

# Add a user to a supplementary group (append=yes keeps existing groups)
ansible all -i hosts.ini -b -m user -a "name=username groups=admin append=yes"
```

## Package management

```bash
# Install / remove with apt (Debian/Ubuntu)
ansible all -i hosts.ini -b -m apt -a "name=nginx state=present update_cache=yes"
ansible all -i hosts.ini -b -m apt -a "name=nginx state=absent"

# Upgrade everything with apt
ansible all -i hosts.ini -b -m apt -a "upgrade=dist update_cache=yes"

# Update the package cache only
ansible all -i hosts.ini -b -m apt -a "update_cache=yes"

# Install / remove with dnf (RHEL 8+/Fedora; use yum only on EL7)
ansible all -i hosts.ini -b -m dnf -a "name=nginx state=present"
ansible all -i hosts.ini -b -m dnf -a "name=httpd state=absent"

# Upgrade everything with dnf
ansible all -i hosts.ini -b -m dnf -a "name=* state=latest"

# Distro-agnostic install (picks apt/dnf/etc. automatically)
ansible all -i hosts.ini -b -m package -a "name=htop state=present"
```

## Managing services (service / systemd modules)

```bash
ansible all -i hosts.ini -b -m service -a "name=nginx state=started"
ansible all -i hosts.ini -b -m service -a "name=nginx state=stopped"
ansible all -i hosts.ini -b -m systemd -a "name=nginx state=restarted"
ansible all -i hosts.ini -b -m systemd -a "name=nginx enabled=yes"
ansible all -i hosts.ini -b -m systemd -a "daemon_reload=yes"
```

## Reboot and shutdown

```bash
# Reboot and wait for hosts to come back
ansible all -i hosts.ini -b -m reboot

# Shut down (the connection will drop; that's expected)
ansible all -i hosts.ini -b -m community.general.shutdown
```

## Mounts

```bash
# Mount a filesystem and persist it in /etc/fstab
ansible all -i hosts.ini -b -m ansible.posix.mount -a "path=/mnt/mydisk src=/dev/sdb1 fstype=ext4 state=mounted"

# Unmount but keep the fstab entry
ansible all -i hosts.ini -b -m ansible.posix.mount -a "path=/mnt/mydisk state=unmounted"
```

## Cron jobs

```bash
# Create a cron job (name= is how Ansible finds it again)
ansible all -i hosts.ini -b -m cron -a "name='Backup' minute=0 hour=2 job='/usr/local/bin/backup.sh'"

# Remove it
ansible all -i hosts.ini -b -m cron -a "name='Backup' state=absent"
```

## Module docs from the CLI

```bash
ansible-doc -l | grep apt         # list modules
ansible-doc ansible.builtin.apt   # full docs + examples
ansible-doc -s ansible.builtin.copy   # short snippet
```
