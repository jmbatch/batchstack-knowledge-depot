# Testing and Coverage

Install these in the **project's** environment (not via pipx).

## pytest

```bash
pytest                                   # run all tests
pytest -v                                # verbose
pytest tests/test_file.py::test_func     # one test
pytest -k "login and not slow"           # by name expression
pytest -x --lf                           # stop at first failure / rerun last failures
pytest -s                                # show print() output
```

Minimal test:

```python
# tests/test_math.py
def add(a, b):
    return a + b

def test_add():
    assert add(2, 3) == 5
```

## tox / nox

Run the test suite across several Python versions or environments.

```bash
tox            # runs environments from tox.ini / pyproject.toml
nox            # same idea, configured in Python (noxfile.py)
```

## coverage.py / pytest-cov

```bash
coverage run -m pytest
coverage report -m            # -m shows missing line numbers
coverage html                 # htmlcov/index.html

# or via the pytest plugin
pip install pytest-cov
pytest --cov=mypackage --cov-report=term-missing
```
