# User Management Basics

Create, modify, lock, and remove local users and groups on Debian/Ubuntu.
`adduser`/`deluser` are Debian's friendly wrappers; `useradd`/`userdel` are the low-level tools available everywhere.

```bash
# create a new user (interactive: password, home dir, full name)
sudo adduser dwight

# create a system account for a service (no login shell, no home)
sudo adduser --system --group --no-create-home myservice

# delete a user (keep home) / delete with home directory
sudo deluser dwight
sudo deluser --remove-home dwight

# change a user's home directory and MOVE its contents (-m)
sudo usermod -d /new/home/dwight -m dwight

# change login shell
sudo usermod -s /bin/zsh dwight   # or, as the user: chsh -s /bin/zsh

# lock a user's account (disables password login; SSH keys may still work)
sudo passwd -l dwight

# unlock a user's account
sudo passwd -u dwight

# fully disable an account, including key-based logins
sudo usermod -L -e 1 dwight      # lock + expire

# check user groups
groups dwight
id dwight

# add a user to a group (-a = append; without it, other groups are REMOVED)
sudo usermod -aG <group> dwight
# grant sudo
sudo usermod -aG sudo dwight     # RHEL family: wheel

# remove a user from a group
sudo gpasswd -d dwight <group>

# create / delete a group
sudo groupadd devs
sudo groupdel devs

# set or reset a user's password
sudo passwd dwight

# force a password change at next login
sudo passwd -e dwight

# password aging info
sudo chage -l dwight
```

## Useful files

| File | Contents |
| --- | --- |
| `/etc/passwd` | Accounts (name, UID, GID, home, shell) |
| `/etc/shadow` | Password hashes and aging (root only) |
| `/etc/group` | Groups and members |
| `/etc/sudoers`, `/etc/sudoers.d/` | sudo rules; always edit with `sudo visudo` / `sudo visudo -f /etc/sudoers.d/file` |

## Who's logged in

```bash
who        # current sessions
w          # sessions + what they're running
last -n 20 # recent logins
lastlog    # last login per user
```

> Group membership changes apply at the user's **next login** (or run `newgrp <group>` in the current shell).
