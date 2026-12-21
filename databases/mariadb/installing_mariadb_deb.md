# Installing MariaDB on Debian / Ubuntu

Install MariaDB from the distro repos, secure it, and manage the service.

Related: [../mysql/installing_mysql_deb.md](../mysql/installing_mysql_deb.md)

## Install the MariaDB package

1. Update the package index

    ```bash
    sudo apt update
    ```

2. Install the server

    ```bash
    sudo apt install -y mariadb-server
    ```

3. Test access to the console. On a fresh install `root` uses **unix_socket** auth,
   so you must be root (`sudo`). No password is needed.

    ```bash
    sudo mariadb
    ```

## Manage the MariaDB service

| Action | Command |
| --- | --- |
| Start now **and** at boot | `sudo systemctl enable --now mariadb` |
| Status | `sudo systemctl status mariadb` |
| Start | `sudo systemctl start mariadb` |
| Stop (drops all connections) | `sudo systemctl stop mariadb` |
| Restart | `sudo systemctl restart mariadb` |
| Logs | `sudo journalctl -u mariadb -e` |

## Secure the server

```bash
sudo mariadb-secure-installation
```

Recommended answers:

| Prompt | Answer | Why |
| --- | --- | --- |
| `Enter current password for root (enter for none):` | ENTER | No root password yet |
| `Switch to unix_socket authentication [Y/n]` | **n** (default setup already uses it) | Answering `n` keeps the current setup. Answer `Y` only if root was previously password-only. |
| `Change the root password? [Y/n]` | Y (optional) | Adds a password as a second login method. Store it in your password manager. |
| `Remove anonymous users? [Y/n]` | Y | |
| `Disallow root login remotely? [Y/n]` | Y | |
| `Remove test database and access to it? [Y/n]` | Y | |
| `Reload privilege tables now? [Y/n]` | Y | Applies the changes |

Sample output:

```text
Remove anonymous users? [Y/n] y
 ... Success!
Disallow root login remotely? [Y/n] y
 ... Success!
Remove test database and access to it? [Y/n] y
 - Dropping test database...
 ... Success!
Reload privilege tables now? [Y/n] y
 ... Success!
```

No restart is required. The script applies its changes live.

## Access MariaDB

1. Log in as root:

    ```bash
    sudo mariadb            # unix_socket (always works for the OS root user)
    mariadb -u root -p      # password login, if you set one above
    ```

2. List databases:

    ```text
    MariaDB [(none)]> SHOW DATABASES;
    +--------------------+
    | Database           |
    +--------------------+
    | information_schema |
    | mysql              |
    | performance_schema |
    | sys                |
    +--------------------+
    4 rows in set (0.000 sec)
    ```

3. Type `QUIT;` (or `\q`) and press ENTER to exit.

## Create an application database and user

```sql
CREATE DATABASE appdb CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'appuser'@'localhost' IDENTIFIED BY 'a-strong-password';
GRANT ALL PRIVILEGES ON appdb.* TO 'appuser'@'localhost';
```

## Configuration files

- Server settings: `/etc/mysql/mariadb.conf.d/50-server.cnf`
- Remote access: change `bind-address = 127.0.0.1`, create a user for the remote host, open TCP/3306, then `sudo systemctl restart mariadb`.

## Uninstall

```bash
sudo systemctl stop mariadb
sudo apt purge -y 'mariadb-server*' 'mariadb-client*' mariadb-common
sudo mv /var/lib/mysql /var/lib/mysql_backup_$(date +%F)   # MariaDB uses the same data dir
sudo apt autoremove -y
```
