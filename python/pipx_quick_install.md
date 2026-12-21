# pipx Quick Install

Install global Python developer tools, each isolated in its own virtual environment.

```bash
sudo apt install -y pipx && pipx ensurepath   # then open a new shell

pipx install uv
pipx install poetry
pipx install ruff
pipx install black
pipx install isort
pipx install mypy
pipx install httpie
pipx install pre-commit
pipx install ansible-lint
```

> **Don't pipx-install `pytest` (or other test runners and libraries).** They need to import your
> project and its dependencies, so install them in the project's venv (`pip install pytest` /
> `uv add --dev pytest`).

Maintenance:

```bash
pipx list
pipx upgrade-all
pipx reinstall-all     # after upgrading the system Python
```

Related: [package_env_mgmt.md](package_env_mgmt.md)
