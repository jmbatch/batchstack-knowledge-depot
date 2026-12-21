# Debugging and Dev Tools

## ipython

Interactive Python shell with tab completion, history, and `%magic` commands.

```bash
pip install ipython
ipython
```

## pdb / breakpoint()

The built-in debugger.

```bash
python -m pdb script.py      # start under the debugger
python -m pdb -c continue script.py   # run until an exception, then drop into pdb
```

Or drop a breakpoint in code:

```python
def compute(x):
    breakpoint()      # pauses here (Python 3.7+); set PYTHONBREAKPOINT=0 to disable
    return x * 2
```

Common commands: `n` next, `s` step in, `c` continue, `l` list, `p expr` print, `pp` pretty-print, `w` stack, `q` quit.

## rich

Pretty terminal output, tracebacks, and logging.

```bash
pip install rich
```

```python
from rich.console import Console
from rich.traceback import install

install()                    # pretty tracebacks everywhere
console = Console()
console.print({"status": "ok", "items": [1, 2, 3]})
console.log("[bold green]done[/]")
```

## httpie

Command-line HTTP client.

```bash
http GET https://api.example.com/items
http POST https://api.example.com/items name=foo enabled:=true   # := sends JSON non-string values
```
