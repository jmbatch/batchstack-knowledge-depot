# Installing and Updating Local .deb Packages

How to install or upgrade a package from a downloaded `.deb` file, preview it, and roll back.

Related: [../../cheatsheets/apt.md](../../cheatsheets/apt.md)

## Option 1: apt (preferred)

```bash
sudo apt install ./package.deb
```

- Installs or upgrades, **and resolves dependencies** from your configured repos.
- A path is required so apt treats it as a file. For the current directory use `./`; absolute paths work too.

Upgrade only if the package is already installed:

```bash
sudo apt install --only-upgrade ./package.deb
```

## Option 2: dpkg (low level)

```bash
sudo dpkg -i package.deb
```

- Installs or upgrades the package.
- **Does not resolve dependencies.** If deps are missing, the package is left unconfigured; fix with:

```bash
sudo apt --fix-broken install
```

## Option 3: gdebi (lightweight dependency resolver)

```bash
sudo apt install gdebi-core
sudo gdebi package.deb
```

- Installs the `.deb` and pulls in its dependencies.
- Handy on minimal systems or for a clear "what will this install" prompt.

## Optional extras

### Dry run / preview

```bash
sudo apt install --simulate ./package.deb      # -s for short
```

### Inspect a .deb before installing

```bash
dpkg -I package.deb                 # control info: version, Depends, maintainer
dpkg -I package.deb | grep -i depends
dpkg -c package.deb                 # list the files it would install
```

### Query installed state

```bash
dpkg -l packagename                 # installed version (ii = installed)
apt policy packagename              # installed vs candidate version and source repo
```

### Rollback / downgrade

Install the older file. apt shows a **DOWNGRADE** warning and asks you to confirm:

```bash
sudo apt install ./older-version.deb
```

With dpkg (downgrades are allowed by default; dpkg just prints a warning):

```bash
sudo dpkg -i older-version.deb
```

Keep it from being upgraded again:

```bash
sudo apt-mark hold packagename
```

### Remove

```bash
sudo apt remove packagename         # keep config
sudo apt purge packagename          # remove config too
```
