# Passwordless SSH Authentication

Set up key-based SSH login from a client to a server, then optionally disable password logins.

Related: [../../git/setting_up_git_ssh.md](../../git/setting_up_git_ssh.md) (SSH keys for GitHub)

The examples assume:

- Server: `debian01.lab` (IP `10.0.0.45`)
- Remote user: `admin`

## Step 1: Generate an SSH keypair (on the client)

```bash
ssh-keygen -t ed25519 -C "me@laptop" -f ~/.ssh/id_ed25519
```

- `-t ed25519`: modern algorithm (smaller keys and faster than RSA; use `-t rsa -b 4096` only for very old servers).
- `-C`: just a comment, usually your email or `user@host`.
- `-f`: output path (`~/.ssh/id_ed25519` is the default anyway).
- Set a passphrase, and use `ssh-agent` so you only type it once per session.

This produces:

```text
~/.ssh/id_ed25519       # private key: never leaves your client
~/.ssh/id_ed25519.pub   # public key: safe to share
```

## Step 2: Copy the public key to the server

### With ssh-copy-id (recommended)

```bash
ssh-copy-id -i ~/.ssh/id_ed25519.pub admin@debian01.lab
```

This logs in with your password once, then:

1. Creates `~/.ssh/` on the server if missing (with correct permissions).
2. Appends your public key to `~/.ssh/authorized_keys`.

### Manual way (without ssh-copy-id)

```bash
cat ~/.ssh/id_ed25519.pub | ssh admin@debian01.lab \
  "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

## Step 3: Check permissions on the server

SSH is picky about permissions. If key login doesn't work, run on the server:

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
chmod go-w ~                     # home directory must not be group/world-writable
```

Why? With the default `StrictModes yes`, OpenSSH ignores `authorized_keys` if it or its parent
directories are writable by other users.

## Step 4: Test passwordless login

```bash
ssh admin@debian01.lab
```

If it logs you straight in (or only asks for your **key passphrase**, not the server password), it worked.

## Step 5 (optional): Client config shortcut

`~/.ssh/config` on the client:

```sshconfig
Host debian01
  HostName 10.0.0.45
  User admin
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
```

Now `ssh debian01` is enough (and `scp`, `rsync`, and Ansible all use it).

## Step 6 (optional): Disable password authentication on the server

Only after confirming key login works, **in a second terminal that stays open**:

```bash
sudo tee /etc/ssh/sshd_config.d/10-hardening.conf > /dev/null <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
sudo sshd -t && sudo systemctl reload ssh     # validate before reloading
```

Test a new connection before closing your existing session.

## Troubleshooting

```bash
ssh -v admin@debian01.lab          # client side: which keys are offered and why they're rejected
sudo journalctl -u ssh -f          # server side: auth errors (RHEL: -u sshd)
```

| Message | Cause |
| --- | --- |
| `Permission denied (publickey)` | Key not in `authorized_keys`, wrong user, or bad permissions |
| `Authentication refused: bad ownership or modes` (server log) | Fix permissions (Step 3) |
| `Too many authentication failures` | The agent offers too many keys; add `IdentitiesOnly yes` + `IdentityFile` |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | Server was rebuilt (or MITM). If expected: `ssh-keygen -R debian01.lab` |
