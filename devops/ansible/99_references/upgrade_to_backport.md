# Upgrade Ansible from Debian Backports

Move an apt-installed Ansible on Debian stable to the newer version in backports, and keep it there.
Examples use `bookworm` (Debian 12). Substitute `trixie` on Debian 13.

1. Add the backports repo

    ```bash
    echo "deb http://deb.debian.org/debian bookworm-backports main" \
      | sudo tee /etc/apt/sources.list.d/backports.list
    sudo apt update
    ```

2. Check which versions are available

    ```bash
    apt policy ansible
    ```

    You'll see something like this. Note that backports has priority **100**, so apt won't pick it by itself:

    ```text
    ansible:
      Installed: 7.7.0+dfsg-3
      Candidate: 7.7.0+dfsg-3
      Version table:
         9.x.x+dfsg-1~bpo12+1 100
            100 http://deb.debian.org/debian bookworm-backports/main amd64 Packages
     *** 7.7.0+dfsg-3 500
            500 http://deb.debian.org/debian bookworm/main amd64 Packages
            100 /var/lib/dpkg/status
    ```

    (The `ansible` package version is the community bundle version; `ansible --version` shows the `ansible-core` version, e.g. 2.14 vs 2.16.)

3. Upgrade from backports

    ```bash
    sudo apt install -t bookworm-backports ansible
    ```

4. Verify

    ```bash
    ansible --version
    ```

5. Pin it so future `apt upgrade` runs follow backports

    ```bash
    sudo tee /etc/apt/preferences.d/ansible-backports.pref > /dev/null <<'EOF'
    Package: ansible ansible-core
    Pin: release a=bookworm-backports
    Pin-Priority: 990
    EOF
    ```

    Confirm the candidate now comes from backports (no `apt update` is needed for pin changes):

    ```bash
    apt policy ansible ansible-core
    ```

## Roll back

```bash
sudo rm /etc/apt/preferences.d/ansible-backports.pref
sudo apt install ansible/bookworm ansible-core/bookworm   # explicit downgrade to stable
```
