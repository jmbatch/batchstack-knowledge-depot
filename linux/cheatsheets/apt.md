# Debian Package Management (apt / dpkg)

`apt` is the friendly front end (resolves dependencies, talks to repos); `dpkg` installs/queries
individual `.deb` files. Commands that change the system need `sudo`.

Related: [../utilities/apt/updating_deb_packages.md](../utilities/apt/updating_deb_packages.md) (installing/upgrading local `.deb` files)

## Searching & inspecting packages

| Action | Command |
| --- | --- |
| Search for a package | `apt search <term>` |
| Show detailed info about a package | `apt show <package>` |
| List files installed by a package | `dpkg -L <package>` |
| Find which installed package owns a file | `dpkg -S /path/to/file` |
| Find which package *would* provide a file (not installed) | `apt-file search <file>` (`apt install apt-file && apt-file update`) |
| List manually installed packages | `apt-mark showmanual` |

## Installing & removing packages

| Action | Command |
| --- | --- |
| Install a package | `apt install <package>` |
| Install a specific version | `apt install <package>=<version>` |
| Install a local `.deb` (resolves deps) | `apt install ./file.deb` |
| Install a `.deb` with dpkg | `dpkg -i file.deb` *(then `apt -f install` to fix missing deps)* |
| Remove a package (keep config) | `apt remove <package>` |
| Remove a package and its config | `apt purge <package>` |
| Remove unused dependencies | `apt autoremove` |
| Fix broken dependencies | `apt --fix-broken install` |
| Reinstall a package | `apt install --reinstall <package>` |

## Updating & upgrading

| Action | Command |
| --- | --- |
| Update package index | `apt update` |
| Upgrade installed packages (never removes packages) | `apt upgrade` |
| Full upgrade (may remove packages to resolve conflicts) | `apt full-upgrade` |
| List upgradable packages | `apt list --upgradable` |
| Simulate an upgrade (dry run) | `apt -s upgrade` |
| Upgrade a single package | `apt install --only-upgrade <package>` |

## Holding packages

| Action | Command |
| --- | --- |
| Prevent a package from upgrading | `apt-mark hold <package>` |
| Release the hold | `apt-mark unhold <package>` |
| List held packages | `apt-mark showhold` |

## Package info & dependencies

| Action | Command |
| --- | --- |
| List dependencies of a package | `apt depends <package>` |
| Reverse dependencies (what needs it) | `apt rdepends <package>` |
| Check install status | `dpkg -s <package>` |
| Check installed version | `dpkg -l <package>` or `dpkg -l \| grep <pattern>` |
| Which version would be installed, and from which repo | `apt policy <package>` |
| List all installed packages | `apt list --installed` (or `dpkg -l`) |

## Repositories

| Action | Command |
| --- | --- |
| Where repos are defined | `/etc/apt/sources.list`, `/etc/apt/sources.list.d/*.list` / `*.sources` |
| Where third-party signing keys go | `/etc/apt/keyrings/` (referenced with `signed-by=` / `Signed-By:`) |
| Show configured repos and priorities | `apt policy` |

> `apt-key` is deprecated. Store each repo's key in `/etc/apt/keyrings/` and reference it from that repo's entry.

## System cleanup

| Action | Command |
| --- | --- |
| Delete all downloaded `.deb` files from the cache | `apt clean` |
| Delete only cached `.deb` files that can no longer be downloaded | `apt autoclean` |
| Purge leftover config of removed packages | `apt purge '~c'` |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Interrupted install / broken `dpkg` state | `sudo dpkg --configure -a`, then `sudo apt --fix-broken install` |
| `Could not get lock /var/lib/dpkg/lock-frontend` | Another apt/dpkg (often `unattended-upgrades`) is running. Find it with `sudo lsof /var/lib/dpkg/lock-frontend` or `ps aux \| grep -E 'apt\|dpkg'` and **wait** for it. Delete lock files only if you're certain no apt/dpkg process exists, then run `sudo dpkg --configure -a`. |
| Reconfigure a package interactively | `sudo dpkg-reconfigure <package>` |
| `NO_PUBKEY` / signature errors | The repo's signing key is missing or expired; re-download it to `/etc/apt/keyrings/` |
| `externally-managed-environment` from pip | Use `apt install python3-<pkg>`, a venv, or pipx (PEP 668) |

## Using aptitude (TUI with a smarter resolver)

```bash
sudo apt install aptitude
sudo aptitude                    # interactive
aptitude why <package>           # why is this installed?
```
