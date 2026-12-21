# Python Package and Environment Management

Tools for installing packages, isolating environments, and managing project dependencies.

| Tool | Use it for |
| --- | --- |
| `venv` + `pip` | Built-in; one virtual environment per project |
| `pipx` | Installing Python **CLI tools** globally, each in its own venv |
| `uv` | Fast all-in-one: venvs, pip-compatible installs, project management, Python versions |
| `poetry` | Project dependency management + packaging |
| `conda` | Python plus non-Python (C/CUDA) dependencies, data science stacks |

> **Debian 12+/Ubuntu 23.04+:** `pip install` against the system Python fails with
> `error: externally-managed-environment` (PEP 668). Install into a venv, use pipx for tools,
> or use `apt install python3-<name>`. Don't use `--break-system-packages` unless you know why.

## venv (built-in)

```bash
sudo apt install -y python3-venv     # Debian/Ubuntu need this package
python3 -m venv .venv                # create
source .venv/bin/activate            # activate (Linux/macOS)
# .venv\Scripts\activate             # activate (Windows PowerShell/cmd)
deactivate
```

## pip

```bash
pip install requests                 # install a package
pip install 'requests>=2.31,<3'      # with a version range
pip list                             # installed packages
pip show requests                    # details
pip install -r requirements.txt      # install from file
pip freeze > requirements.txt        # pin the current env
pip install -e .                     # editable install of the current project
```

## pipx (CLI tools)

```bash
sudo apt install -y pipx && pipx ensurepath
pipx install ruff                    # install a tool
pipx run pycowsay moo                # run without installing permanently
pipx upgrade-all
pipx uninstall ruff
```

See [pipx_quick_install.md](pipx_quick_install.md) for a starter set of tools.

## uv

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh   # or: pipx install uv

uv venv                              # create .venv
uv pip install requests              # pip-compatible, much faster
uv init myproject && cd myproject    # new project with pyproject.toml
uv add requests                      # add a dependency (updates uv.lock)
uv run python main.py                # run inside the project env
uv python install 3.13               # manage Python versions
uvx ruff check .                     # run a tool ad hoc (like pipx run)
```

## poetry

```bash
pipx install poetry
poetry new myproject                 # create project
poetry add requests                  # add dependency
poetry add --group dev pytest        # dev dependency
poetry install                       # install from poetry.lock
poetry run python main.py            # run in the env
eval "$(poetry env activate)"        # activate the venv (Poetry 2.x; `poetry shell` needs a plugin now)
```

## conda

```bash
conda create -n myenv python=3.12
conda activate myenv
conda install numpy
conda env export > environment.yml
```
