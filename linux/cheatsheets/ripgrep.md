# ripgrep (rg) Cheat Sheet

Fast recursive search. By default `rg` skips files ignored by `.gitignore`, hidden files, and binary files.

Install: `sudo apt install ripgrep`

## Basic usage

```bash
rg "pattern"            # search recursively from the current directory
rg -i "pattern"         # case-insensitive
rg -S "pattern"         # smart case: insensitive unless the pattern has uppercase
rg -w "pattern"         # whole words only
rg -x "pattern"         # match the entire line
rg -F "a.b*c"           # fixed string (no regex)
rg -v "pattern"         # invert: lines NOT matching
```

## File and directory control

```bash
rg "pattern" file.txt       # search a single file
rg "pattern" dir/           # search a specific directory
rg "pattern" -g "*.py"      # glob filter, handled by rg (recursive, works in any dir)
rg "pattern" -g "!*.log"    # exclude files by glob
rg "pattern" --hidden       # include hidden files/dirs (still respects .gitignore)
rg "pattern" --no-ignore    # ignore .gitignore rules
rg "pattern" -uuu           # search everything: hidden + ignored + binary
rg "pattern" --max-depth 2  # limit recursion depth
```

> `rg "pattern" *.py` uses **shell** globbing, so it only matches `.py` files in the current
> directory and doesn't recurse. Prefer `-g "*.py"` or `-t py`.

## Output options

```bash
rg -n "pattern"             # line numbers (default when output is a terminal)
rg -C 3 "pattern"           # 3 lines of context around matches
rg -A 2 "pattern"           # 2 lines after
rg -B 2 "pattern"           # 2 lines before
rg -o "pattern"             # only the matched text
rg --no-heading -N "pattern"   # grep-style output for piping
rg -r '$1' 'ver=(\S+)' -o   # print a capture group (replace in OUTPUT only; files untouched)
```

## Regex

```bash
rg "^ERROR"             # lines starting with ERROR
rg "foo|bar"            # foo or bar
rg "\d{3}-\d{2}-\d{4}"  # SSN-like pattern
rg -U "start.*\n.*end"  # multiline match
rg -P "(?<=user=)\w+"   # PCRE2: lookbehind/lookahead (-P = --pcre2)
```

## File type filtering

```bash
rg "pattern" -t py          # only Python files (--type py)
rg "pattern" -T sql         # exclude SQL files (--type-not sql)
rg --type-list              # all known types
```

## Listing and counting

```bash
rg -l "pattern"             # list files that CONTAIN a match
rg --files-without-match "pattern"   # files with no match
rg --files                  # list files rg WOULD search (no pattern; useful with -g)
rg --files -g "*.md"        # e.g. every markdown file, respecting .gitignore
rg -c "pattern"             # count matching LINES per file
rg --count-matches "pattern"   # count every match (several per line possible)
rg --stats "pattern"        # summary at the end
rg --json "pattern"         # JSON output for scripting
```

## Alias examples

```bash
alias rgi='rg -i'
alias rga='rg --hidden --no-ignore'      # search everything
# a ~/.ripgreprc with one flag per line, enabled by RIPGREP_CONFIG_PATH:
#   --smart-case
#   --hidden
#   --glob=!.git/
export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
```
