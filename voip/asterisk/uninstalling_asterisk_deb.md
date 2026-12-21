# Uninstalling Asterisk (Source Install)

Remove an Asterisk build installed with [installing_asterisk_deb.md](installing_asterisk_deb.md).

> Back up anything you want to keep first: `sudo tar czf ~/asterisk-backup-$(date +%F).tgz /etc/asterisk /var/lib/asterisk /var/spool/asterisk`

## 1. Stop the Asterisk Service

Before uninstalling, make sure the Asterisk service is stopped:

```bash
sudo systemctl stop asterisk
```

## 2. Uninstall Asterisk Binaries

If you installed Asterisk from source, there's no single package to uninstall, but you can use the original source directory to uninstall the binaries.

1. **Go to the source directory you built from** (e.g. `/usr/src/asterisk-22.x.y`):

    ```bash
    cd /usr/src/asterisk-22.*/
    ```

2. **Remove the installed files**:

    ```bash
    sudo make uninstall        # binaries, modules, docs
    # or: sudo make uninstall-all   # ALSO deletes /etc/asterisk configs, sounds, and logs
    ```

3. **Clean up additional compiled files:**

    ```bash
    sudo make clean
    sudo make distclean
    ```

## 3. Remove Configuration Files and Directories

**Remove the configuration directories and files, including logs and data directories:**

```bash
sudo rm -rf /etc/asterisk 
sudo rm -rf /var/lib/asterisk 
sudo rm -rf /var/log/asterisk 
sudo rm -rf /var/run/asterisk 
sudo rm -rf /var/spool/asterisk 
sudo rm -rf /usr/lib/asterisk 
sudo rm -rf /usr/include/asterisk
```

## 4. Remove Asterisk User and Group

**If you created a dedicated Asterisk user and group, remove them:**

```bash
sudo userdel asterisk
sudo groupdel asterisk
```

## 5. Remove Dependencies (Optional)

**If you want to remove build dependencies, do so carefully.** Other software may need them, so review what `apt` proposes before confirming.

For example:

```bash
sudo apt remove --purge libssl-dev libncurses5-dev libxml2-dev libsqlite3-dev uuid-dev
sudo apt autoremove
```

This is optional, and you can skip this step if you plan to reinstall Asterisk, as these dependencies might still be needed.

## 6. Remove systemd service file

**If a custom `asterisk.service` file was created, remove it** (`make config` may also have installed `/etc/init.d/asterisk` and `/etc/default/asterisk`):

```bash
sudo systemctl disable asterisk 2>/dev/null || true
sudo rm -f /etc/systemd/system/asterisk.service /lib/systemd/system/asterisk.service
sudo rm -f /etc/init.d/asterisk /etc/default/asterisk
```

**Reload `systemd` to reflect the changes:**

```bash
sudo systemctl daemon-reload
```

## 7. Verify Asterisk is removed

```bash
which asterisk          # should print nothing
ls /usr/lib/asterisk    # should not exist
```
