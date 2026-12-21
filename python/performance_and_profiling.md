# Performance and Profiling

## timeit

Benchmark small snippets.

```bash
python3 -m timeit "sum(range(1000))"
# 50000 loops, best of 5: 6.02 usec per loop
```

## cProfile

Profile a whole script (sorted by time spent in each function itself):

```bash
python3 -m cProfile -s tottime script.py
python3 -m cProfile -o profile.out script.py    # save for later analysis
```

Example using [cprofile_demo.py](cprofile_demo.py):

```text
$ python3 cprofile_demo.py
         12 function calls in 1.501 seconds

   Ordered by: internal time

   ncalls  tottime  percall  cumtime  percall filename:lineno(function)
        2    1.500    0.750    1.500    0.750 {built-in method time.sleep}
        3    0.000    0.000    0.000    0.000 {built-in method builtins.sum}
        1    0.000    0.000    1.501    1.501 {built-in method builtins.exec}
        1    0.000    0.000    1.501    1.501 cprofile_demo.py:15(main)
        1    0.000    0.000    0.500    0.500 cprofile_demo.py:8(medium_function)
        1    0.000    0.000    1.000    1.000 cprofile_demo.py:4(slow_function)
        1    0.000    0.000    0.000    0.000 cprofile_demo.py:12(fast_function)
```

- `tottime`: time in the function itself. `cumtime`: including everything it calls.

## Visualizing and sampling

```bash
pip install snakeviz
snakeviz profile.out             # interactive flame-style view in the browser

pipx install py-spy
py-spy top --pid <PID>           # live sampling of a running process, no code changes
py-spy record -o flame.svg -- python3 script.py
```
