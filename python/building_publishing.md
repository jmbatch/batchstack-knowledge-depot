# Building and Publishing Python Packages

Package a project with `pyproject.toml`, build wheels, and publish to (Test)PyPI.

## Minimal layout

```text
mytool/
├── pyproject.toml
├── README.md
├── src/
│   └── mytool/
│       ├── __init__.py
│       └── cli.py
└── tests/
```

## pyproject.toml

```toml
[build-system]
requires = ["hatchling"]
build-backend = "hatchling.build"

[project]
name = "mytool"
version = "0.1.0"
description = "Short description"
readme = "README.md"
requires-python = ">=3.10"
dependencies = ["requests>=2.31"]

[project.scripts]
mytool = "mytool.cli:main"        # creates a `mytool` command on install
```

## Build

```bash
uv build                 # or: pip install build && python -m build
ls dist/                 # mytool-0.1.0.tar.gz (sdist) + mytool-0.1.0-py3-none-any.whl (wheel)
```

Test the wheel in a clean venv:

```bash
python3 -m venv /tmp/t && /tmp/t/bin/pip install dist/*.whl && /tmp/t/bin/mytool --help
```

## Publish

Create an API token on <https://pypi.org> (and <https://test.pypi.org> for practice).

```bash
# TestPyPI first
uv publish --publish-url https://test.pypi.org/legacy/ --token "$TEST_PYPI_TOKEN"
# or with twine:
pip install twine
twine check dist/*
twine upload --repository testpypi dist/*

# Real PyPI
uv publish --token "$PYPI_TOKEN"   # or: twine upload dist/*
```

> In CI, prefer PyPI **Trusted Publishing** (OIDC from GitHub Actions) over stored tokens.

## Versioning tips

- Bump `version` before each release; PyPI never accepts re-uploads of the same version.
- Tag releases in git: `git tag v0.1.0 && git push --tags`.
