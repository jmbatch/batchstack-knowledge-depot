# Uninstalling MySQL on Debian / Ubuntu

Remove MySQL completely, keeping a backup of the data directory until you're sure you don't need it.

Related: [installing_mysql_deb.md](installing_mysql_deb.md)

> **Before you start:** take a logical backup if there's anything you might want later:
> `sudo mysqldump --all-databases --single-transaction > all-databases.sql`

1. Stop the service

    ```bash
    sudo systemctl stop mysql
    ```

2. Remove and purge the packages (purge also deletes package-owned config)

    ```bash
    sudo apt purge -y 'mysql-server*' 'mysql-client*' mysql-common
    ```

3. Move the data directory out of the way (recommended over deleting it straight away)

    ```bash
    sudo mv /var/lib/mysql /var/lib/mysql_backup_$(date +%F)
    ```

4. (optional) Once you're sure, delete the backup and remaining files

    ```bash
    sudo rm -rf /var/lib/mysql_backup_*   # data (irreversible)
    sudo rm -rf /etc/mysql                # leftover config
    sudo rm -rf /var/log/mysql*           # logs
    ```

5. (optional) Remove the `mysql` system user and group

    ```bash
    sudo deluser mysql
    sudo delgroup mysql
    ```

    (`--remove-home` is unnecessary: the user's "home" is the data directory you already handled.)

6. (optional) Remove leftover AppArmor profile cache (Ubuntu)

    ```bash
    sudo rm -f /etc/apparmor.d/cache/usr.sbin.mysqld
    ```

7. Clean up unused dependencies and the package cache

    ```bash
    sudo apt autoremove -y
    sudo apt autoclean
    ```

8. Verify

    ```bash
    dpkg -l | grep -i mysql     # should print nothing (or only 'rc' lines if not purged)
    which mysqld mysql          # should print nothing
    ```
