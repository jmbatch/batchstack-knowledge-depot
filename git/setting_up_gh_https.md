# Setting up GitHub over HTTPS with the `gh` CLI

Authenticate Git to GitHub over HTTPS using the official GitHub CLI, then create and publish a repo.

Related: [setting_up_git_ssh.md](setting_up_git_ssh.md) (SSH keys instead of HTTPS), [git_cheatsheet.md](git_cheatsheet.md)

## Install `gh`

`sudo apt install gh` works on Debian 12+/Ubuntu 22.04+, but the distro package is often far behind.
For the current release, use GitHub's own apt repo:

```bash
sudo mkdir -p -m 755 /etc/apt/keyrings
wget -qO- https://cli.github.com/packages/githubcli-archive-keyring.gpg \
  | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
  | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
sudo apt update
sudo apt install -y gh
gh --version
```

## Log in

```bash
gh auth login
```

Example session:

```text
$ gh auth login
? What account do you want to log into? GitHub.com
? What is your preferred protocol for Git operations? HTTPS
? Authenticate Git with your GitHub credentials? Yes
? How would you like to authenticate GitHub CLI? Login with a web browser

! First copy your one-time code: XXXX-XXXX
Press Enter to open github.com in your browser...
✓ Authentication complete.
- gh config set -h github.com git_protocol https
✓ Configured git protocol
✓ Logged in as <username>
```

Answering **Yes** to "Authenticate Git with your GitHub credentials" registers `gh` as Git's
credential helper, so `git push`/`git pull` over HTTPS just work with no tokens to paste.

```bash
gh auth status          # who am I, which scopes
gh auth setup-git       # (re)wire gh as the git credential helper if needed
gh auth refresh -s workflow   # add a scope later (e.g. to push .github/workflows changes)
```

> On WSL/headless boxes with no browser, choose **Paste an authentication token** instead and
> create a fine-grained token at GitHub → Settings → Developer settings → Personal access tokens.

## Initialize and publish a repo

```bash
# 1) Initialize git in your project
git init -b main

# 2) Make the initial commit
git add .
git commit -m "chore: initial import"

# 3) Create the GitHub repo from the current directory and push it
gh repo create my-project --source=. --public --push
# or --private
```

## Handy `gh` commands

```bash
gh repo clone owner/repo          # clone (uses your configured protocol)
gh repo view --web                # open the repo in a browser
gh pr create --fill               # open a PR from the current branch
gh pr list / gh pr checkout 123   # review PRs locally
gh pr merge 123 --squash --delete-branch
gh issue list / gh issue create
gh run list / gh run watch        # GitHub Actions runs
```
