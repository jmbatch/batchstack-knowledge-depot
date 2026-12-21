# Code Quality and Formatting

Linters, formatters, and type checkers. **ruff** alone now covers what black + flake8 + isort used to do.

## ruff (linter + formatter)

```bash
ruff check .            # lint
ruff check --fix .      # auto-fix
ruff format .           # format (black-compatible)
ruff format --check .   # CI: fail if not formatted
```

Config in `pyproject.toml`:

```toml
[tool.ruff]
line-length = 100
target-version = "py312"

[tool.ruff.lint]
select = ["E", "F", "I", "B", "UP"]   # pycodestyle, pyflakes, isort, bugbear, pyupgrade
```

## black

Opinionated code formatter (ruff format is a drop-in alternative).

```bash
black .                 # format the project
black --check --diff .  # CI check
```

## flake8

PEP 8 / pyflakes linting (superseded by ruff for most projects).

```bash
flake8 .
```

## isort

Sort imports (ruff's `I` rules do the same).

```bash
isort .
isort --profile black .   # compatible with black's style
```

## mypy

Static type checker.

```bash
mypy .
mypy --strict src/
```

## pre-commit (run them all automatically)

`.pre-commit-config.yaml`:

```yaml
repos:
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.8.0            # pin to the current release
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format
```

```bash
pre-commit install
pre-commit run --all-files
```
