# Neat Lesser-Known CLI Tools

Modern replacements and helpers worth installing. Many are in Debian/Ubuntu repos; the rest install
via `cargo`, `pipx`, or a release binary. The bootstrap script
[../scripts/devops-voipeng-bootstrap.sh](../scripts/devops-voipeng-bootstrap.sh) installs most of them.

> **Debian/Ubuntu naming quirks:** `fd` is packaged as `fd-find` (binary `fdfind`), and `bat` installs
> as `batcat`. Alias them: `alias fd=fdfind bat=batcat`.

## Searching

| Tool | What it is | Example |
| --- | --- | --- |
| `rg` (ripgrep) | Fast recursive grep; respects `.gitignore` | `rg -n "TODO"` ([ripgrep.md](ripgrep.md)) |
| `fd` | Friendlier `find`; respects `.gitignore`, colorized | `fd -e pcap` |
| `fzf` | Fuzzy finder for files, history, branches, processes | `Ctrl-R` with fzf keybindings |
| `broot` | Tree-style directory navigator with search and preview | `br` |
| `tldr` | Community-maintained, condensed command examples | `tldr tar` |

## File and text handling

| Tool | What it is | Example |
| --- | --- | --- |
| `bat` | `cat` with syntax highlighting and git integration | `bat -p file.yml` |
| `delta` | Pretty diffs (set as git's pager) | `git config --global core.pager delta` |
| `jq` | JSON slicer | `jq '.items[].name' data.json` |
| `yq` | YAML (and JSON/XML) slicer. Debian's `yq` package is the Python jq-wrapper; the Go version (mikefarah/yq) has different syntax | `yq '.services' compose.yaml` |
| `sd` | Simpler `sed` for find/replace | `sd 'foo' 'bar' file.txt` |
| `hyperfine` | Command benchmarking | `hyperfine 'rg foo' 'grep -r foo .'` |

## DevOps helpers

| Tool | What it is |
| --- | --- |
| `httpie` | Human-friendly HTTP client (`http GET example.com`) |
| `xh` | Fast `httpie`-compatible client written in Rust |
| `glow` | Render Markdown in the terminal |
| `entr` | Run a command when files change (`ls *.py \| entr -c pytest`) |
| `watchexec` | Watch files and run commands, smarter defaults than entr |
| `just` | Modern `make`-like task runner (`justfile`) |
| `direnv` | Per-directory environment variables (`.envrc`) |

## Networking and sysadmin

| Tool | What it is |
| --- | --- |
| `mtr` | Live traceroute + ping (`mtr -rwc 50 host` for a report) |
| `bmon` | Real-time bandwidth monitor |
| `gping` | Ping with a graph |
| `htop` / `btop` | Interactive process/system monitors |
| `ncdu` | Interactive disk usage browser |
| `dust` | Prettier `du` |
| `duf` | Prettier `df` |
| `procs` | `ps` replacement with colors and tree view |
| `doggo` | Modern DNS client (`doggo example.com MX`); the older `dog` project is unmaintained |
| `navi` | Interactive cheatsheet tool ([../utilities/navi/](../utilities/navi/)) |

## Git workflow enhancers

| Tool | What it is |
| --- | --- |
| `lazygit` | Full-featured git TUI |
| `tig` | Text-mode git history browser |
| `gitui` | Fast git TUI written in Rust |
| `gh` | GitHub CLI ([../../git/setting_up_gh_https.md](../../git/setting_up_gh_https.md)) |
