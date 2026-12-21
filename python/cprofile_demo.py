"""Small cProfile demo: run `python3 cprofile_demo.py` and compare tottime per function.

See performance_and_profiling.md for how to read the output.
"""

import cProfile
import time


def slow_function():
    time.sleep(1)
    return sum(range(10000))


def medium_function():
    time.sleep(0.5)
    return sum(range(5000))


def fast_function():
    return sum(range(1000))


def main():
    slow_function()
    medium_function()
    fast_function()


if __name__ == "__main__":
    # Profile main(), sorted by time spent inside each function ("tottime")
    cProfile.run("main()", sort="tottime")
