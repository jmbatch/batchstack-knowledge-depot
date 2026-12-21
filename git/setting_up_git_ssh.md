# Setting up Git with SSH (GitHub)

Install Git on Debian/Ubuntu, configure your identity, and authenticate to GitHub with an SSH key.

Related: [setting_up_gh_https.md](setting_up_gh_https.md) (HTTPS + `gh` CLI), [git_cheatsheet.md](git_cheatsheet.md), [../linux/ssh/passwordless_ssh_auth.md](../linux/ssh/passwordless_ssh_auth.md)

## Step 1: Install Git

```bash
sudo apt update
sudo apt install -y git
git --version
```

## Step 2: Configure your identity

Commits are stamped with these values. Use the email attached to your GitHub account
(or your `ID+username@users.noreply.github.com` address to keep your real email private).

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"

# Optional quality-of-life settings
git config --global init.defaultBranch main     # new repos start on 'main'
git config --global core.editor "nano"          # or vim / "code --wait"
git config --global pull.rebase false           # explicit pull strategy (merge); use true to rebase
git config --global fetch.prune true            # drop deleted remote branches on fetch

# Review everything
git config --global --list
```

> Credential helpers (`credential.helper cache`) only matter for **HTTPS** remotes.
> With SSH, the key (and `ssh-agent`) handles authentication.

## Step 3: Generate an SSH key and add it to GitHub

GitHub removed password authentication for Git operations in 2021, so you need either
an SSH key (this guide) or a token / `gh auth login` for HTTPS.

1. **Generate a key** (accept the default path; set a passphrase if you can):

    ```bash
    ssh-keygen -t ed25519 -C "you@example.com"
    ```

2. **Start the agent and load the key** (two separate commands):

    ```bash
    eval "$(ssh-agent -s)"
    ssh-add ~/.ssh/id_ed25519
    ```

3. **Pin the key for github.com** in `~/.ssh/config` (create the file if needed, `chmod 600 ~/.ssh/config`):

    ```sshconfig
    Host github.com
      HostName github.com
      User git
      IdentityFile ~/.ssh/id_ed25519
      IdentitiesOnly yes
      AddKeysToAgent yes
    ```

4. **Copy the public key** (the `.pub` file, never the private one):

    ```bash
    cat ~/.ssh/id_ed25519.pub
    ```

5. **Add it to GitHub**: profile photo → **Settings** → **SSH and GPG keys** → **New SSH key** → paste it and give it a recognizable title (e.g. `laptop-wsl`).

    Or with the GitHub CLI: `gh ssh-key add ~/.ssh/id_ed25519.pub --title "laptop-wsl"`

6. **Test**:

    ```bash
    ssh -T git@github.com
    # Hi <username>! You've successfully authenticated, but GitHub does not provide shell access.
    ```

## Step 4: Clone and work on a branch

```bash
git clone git@github.com:<your-username>/<your-repo>.git
cd <your-repo>

# switch to an existing branch...
git switch <branch-name>
# ...or create a new one
git switch -c feature/my-change

# edit files, then stage + commit (two commands)
git add .
git commit -m "Describe the change"

# first push of a new branch sets the upstream
git push -u origin feature/my-change
```

Already cloned over HTTPS? Switch the remote to SSH:

```bash
git remote set-url origin git@github.com:<your-username>/<your-repo>.git
git remote -v
```

## Step 5: Multiple admins on the same machine

Each person should use **their own** Linux account, Git identity, and SSH key. Never share a private key.

1. Create the account and grant sudo if needed (two commands):

    ```bash
    sudo adduser newadmin
    sudo usermod -aG sudo newadmin
    ```

2. Each admin repeats **Step 2** (identity) and **Step 3** (their own key, added to their own GitHub account).
3. Grant repository access on GitHub (repo → **Settings** → **Collaborators and teams**). Use branch protection rules if several people push to the same repo.

## Step 6: Verify

- `ssh -T git@github.com` greets the right username for each admin.
- Each admin can clone, commit, and `git push` to a branch they have write access to.
- `git log -1 --format='%an <%ae>'` shows the right author on new commits.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Permission denied (publickey)` | `ssh -vT git@github.com` to see which keys are offered; confirm the `.pub` is on GitHub and `IdentityFile` points to the right key. |
| Prompted for a passphrase every time | Load the key into the agent (`ssh-add`), or add `AddKeysToAgent yes` to `~/.ssh/config`. |
| Port 22 blocked (corporate network) | Use GitHub's SSH-over-443 endpoint: `HostName ssh.github.com` and `Port 443` in the `Host github.com` block. |
| `WARNING: UNPROTECTED PRIVATE KEY FILE` | `chmod 600 ~/.ssh/id_ed25519` and `chmod 700 ~/.ssh`. |
