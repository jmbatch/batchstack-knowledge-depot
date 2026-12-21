# Batchstack Knowledge Depot

A working knowledge base for **DevOps, Linux, networking, databases, Python, React, and VoIP**:
practical guides, cheat sheets, labs, and helper scripts collected from hands-on work.

Every document is self-contained: start with the purpose line at the top, copy the commands, adapt to
your environment. Most examples target **Debian/Ubuntu** (including WSL) unless a note says otherwise.

> **Verify before production.** These are learning and reference notes. Read commands before running
> them, especially anything with `sudo`, `rm`, or firewall/SSH changes.

## Quick navigation

| Area | Start here | Highlights |
| --- | --- | --- |
| **Ansible** | [devops/ansible/](devops/ansible/README.md) | Learning path from install → roles → Vault/Molecule, real-world playbooks, project scaffold script |
| **Docker** | [devops/docker/](devops/docker/README.md) | Install + first container, CLI/Compose patterns, useful images |
| **AWS CLI** | [devops/aws/](devops/aws/README.md) | Install, quick reference, comprehensive guide |
| **Terraform** | [devops/terraform/](devops/terraform/README.md) | Install, EC2 quickstart, credential chain, cheat sheet |
| **Linux** | [linux/](linux/README.md) | apt, ufw, users, ripgrep, tmux, SSH keys, sockets/TCP states, OpenSSL labs, RHEL Hyper-V lab, bootstrap scripts |
| **Git** | [git/](git/README.md) | SSH and HTTPS (`gh`) setup, everyday cheat sheet |
| **Databases** | [databases/](databases/README.md) | MySQL and MariaDB install/uninstall |
| **NetOps** | [netops/](netops/README.md) | Learning path, RFC list, TLS overview + CA lab |
| **VoIP** | [voip/](voip/README.md) | Asterisk, SIPp, TLS/SRTP, tools catalogue and quick reference, RFCs |
| **Python** | [python/](python/README.md) | Environments (venv/pipx/uv/poetry), quality tools, testing, profiling, packaging |
| **React** | [react/](react/README.md) | First Next.js + Tailwind + shadcn/ui project |

## Repository structure

```text
.
├── databases/      MySQL and MariaDB on Debian/Ubuntu
├── devops/
│   ├── ansible/    00_basics → 05_real_world_examples, 99_references, helper scripts
│   ├── aws/        AWS CLI v2
│   ├── docker/     Docker Engine, CLI, Compose
│   └── terraform/  Terraform + AWS
├── git/            Git/GitHub setup and cheat sheet
├── linux/          cheatsheets/, openssl/, ssh/, utilities/ (apt, navi, tmux), scripts/
├── netops/         Networking learning path, RFCs, tls/
├── python/         Tooling notes + cProfile demo
├── react/          First React/Next.js project
├── voip/           asterisk/, sipp/, tools/, TLS and RFC notes
└── scripts/        Repo maintenance (link checker)
```

## Helper scripts

| Script | Purpose |
| --- | --- |
| [devops/ansible/ansible_project_init.sh](devops/ansible/ansible_project_init.sh) | Scaffold an Ansible project (roles, inventory, Makefile) |
| [devops/ansible/bootstrap_docker_ansible_hosts.sh](devops/ansible/bootstrap_docker_ansible_hosts.sh) | Spin up containers as Ansible practice targets |
| [linux/scripts/devops-voipeng-bootstrap.sh](linux/scripts/devops-voipeng-bootstrap.sh) | Install the DevOps and/or VoIP toolboxes (menu or flags) |
| [linux/scripts/bootstrap-devops.sh](linux/scripts/bootstrap-devops.sh) / [bootstrap-voip-eng.sh](linux/scripts/bootstrap-voip-eng.sh) | Single-purpose versions of the above |
| [linux/scripts/setup-navi-voip.sh](linux/scripts/setup-navi-voip.sh) | Install VoIP cheats for [navi](https://github.com/denisidoro/navi) |
| [scripts/check_links.py](scripts/check_links.py) | Verify every relative Markdown link in the repo resolves |

Read a script before running it. Most install packages with `sudo` and append aliases to `~/.bashrc`.

## Finding things

```bash
rg -n "search terms"                    # ripgrep (recommended): fast, respects .gitignore
rg -n -t md "pjsip"                     # only Markdown files
rg -l "Vault"                           # just the file names
grep -Rni "search terms" .              # plain grep fallback
```

Use a Markdown preview (VS Code: `Ctrl+Shift+V`) or browse on GitHub for the best reading experience.

## Conventions

- **File names:** lowercase with underscores (`installing_mysql_deb.md`). No spaces. Numbered prefixes (`00_`, `01_`) mark a reading order.
- **Document shape:** H1 title → one-line purpose → *Related:* links → prerequisites → steps → verification → troubleshooting.
- **Code blocks:** always tag the language (`bash`, `yaml`, `ini`, `hcl`, `powershell`, `text` for output). Keep commands copy-paste friendly, one command per line.
- **Placeholders:** use `<angle_brackets>` for values to replace, and documentation IP ranges (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) or `10.x` lab ranges in examples.
- **Links:** relative links between docs, so they work on GitHub, in VS Code, and offline.
- **No secrets:** never commit real passwords, keys, tokens, or internal hostnames.

## Contributing / maintaining

1. Create a branch, add or edit notes following the conventions above.
2. Run the checks locally:

    ```bash
    python3 scripts/check_links.py                 # broken relative links
    shellcheck devops/ansible/*.sh linux/scripts/*.sh
    ```

3. Open a pull request. GitHub Actions runs the same checks ([.github/workflows/docs-ci.yml](.github/workflows/docs-ci.yml)).

## Roadmap

- [x] Per-folder README indexes
- [x] Link checker + shellcheck in CI
- [ ] Fix the navi `.cheat` files in [linux/utilities/navi/](linux/utilities/navi/): they use `{{var}}`, indented commands, and `% description` lines, but navi expects `<var>`, unindented commands, `% tags`, and `# description`. Some flags also need correcting
- [ ] Fill in [voip/tools/nmap.md](voip/tools/nmap.md)
- [ ] Optional: publish as a static site (MkDocs Material) with search

## License and use

No license file has been added yet, so all rights are reserved by default. Content is provided for
personal learning and reference. Verify commands and adapt them to your environment before running
them anywhere that matters.
