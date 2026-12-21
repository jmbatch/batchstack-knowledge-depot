# Linting: ansible-lint and yamllint

Catch bugs, deprecated syntax, and style drift before you run a playbook.

## Install

```bash
pipx install ansible-lint     # bundles yamllint as a dependency
# or in your project venv
pip install ansible-lint
```

## Run

```bash
ansible-lint                         # lint the whole project (auto-detects playbooks/roles)
ansible-lint playbooks/site.yml
ansible-lint --fix                   # auto-fix what it safely can (FQCNs, yaml truthy, ...)
ansible-lint --profile production    # strictest built-in profile
ansible-lint -L                      # list all rules
yamllint .                           # pure YAML style checks
```

## Profiles (from loosest to strictest)

`min` → `basic` → `moderate` → `safety` → `shared` → `production`

Start with `basic` on an old codebase, then tighten.

## Config: `.ansible-lint`

```yaml
---
profile: moderate
exclude_paths:
  - .cache/
  - collections/
  - galaxy_roles/
skip_list:
  - yaml[line-length]
warn_list:
  - experimental
# enable_list:
#   - no-same-owner
```

## Config: `.yamllint`

```yaml
---
extends: default
rules:
  line-length:
    max: 160
  truthy:
    allowed-values: ["true", "false"]
  comments:
    min-spaces-from-content: 1
  document-start: disable
```

## Rules you'll hit most

| Rule | Meaning | Fix |
| --- | --- | --- |
| `fqcn[action-core]` | Use `ansible.builtin.copy`, not `copy` | `--fix` handles it |
| `name[missing]` | Every task needs a `name:` | Add one |
| `yaml[truthy]` | `yes`/`no` instead of `true`/`false` | `--fix` |
| `no-changed-when` | `command`/`shell` without `changed_when` | Add `changed_when:` or `creates:` |
| `risky-file-permissions` | File created without explicit `mode` | Add `mode: "0644"` |
| `package-latest` | `state: latest` in production roles | Use `present` (patch roles excepted) |
| `var-naming[no-role-prefix]` | Role vars not prefixed with role name | Rename |
| `command-instead-of-module` | `command: apt ...` where a module exists | Use the module |

## Silencing one task

```yaml
- name: Legacy installer
  ansible.builtin.shell: curl -fsSL https://example.com/install.sh | bash  # noqa: command-instead-of-module
```

## Pre-commit hook

`.pre-commit-config.yaml`:

```yaml
repos:
  - repo: https://github.com/ansible/ansible-lint
    rev: v25.1.0          # pin to a current release tag
    hooks:
      - id: ansible-lint
```

```bash
pipx install pre-commit
pre-commit install
pre-commit run --all-files
```

## CI (GitHub Actions)

```yaml
- uses: actions/checkout@v4
- uses: ansible/ansible-lint@main   # pin to a release tag in real use
```
