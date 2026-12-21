# Installing MySQL on Debian / Ubuntu

Install MySQL Server, secure it, and create an application database and user.

Related: [uninstalling_mysql_deb.md](uninstalling_mysql_deb.md), [../mariadb/installing_mariadb_deb.md](../mariadb/installing_mariadb_deb.md)

> **Debian vs Ubuntu:** Ubuntu ships `mysql-server` in its own repos. **Debian does not.** On Debian,
> `default-mysql-server` installs **MariaDB**. To get Oracle MySQL on Debian, add the official
> MySQL APT repository first (Step 0). If MariaDB is fine for you, follow the
> [MariaDB guide](../mariadb/installing_mariadb_deb.md) instead.

## Step 0 (Debian only): Add the MySQL APT repository

1. Download the latest `mysql-apt-config_*.deb` from <https://dev.mysql.com/downloads/repo/apt/>.
2. Install it and pick the MySQL series you want (e.g. 8.4 LTS) in the dialog:

    ```bash
    sudo apt install ./mysql-apt-config_*_all.deb
    ```

## Step 1: Update the package index

```bash
sudo apt update
```

## Step 2: Install MySQL Server

```bash
sudo apt install -y mysql-server
```

## Step 3: Start and enable the service

The package normally starts MySQL for you. Make sure it is running and starts at boot:

```bash
sudo systemctl enable --now mysql
sudo systemctl status mysql
```

## Step 4: Secure the installation

```bash
sudo mysql_secure_installation
```

The script walks through:

- Enabling the VALIDATE PASSWORD component (optional)
- Removing anonymous users
- Disallowing remote root login
- Removing the test database
- Reloading privilege tables

> On Ubuntu, `root@localhost` uses the `auth_socket` plugin by default. That means `sudo mysql`
> logs you in **without a password**, and the script may skip setting a root password. That's the
> recommended setup: use `sudo mysql` for admin work and create separate password-based users for
> applications (Step 6).

## Step 5: Verify

```bash
sudo mysql                       # auth_socket (Ubuntu default)
# or, if root has a password:
mysql -u root -p
```

```sql
SELECT VERSION();
SHOW DATABASES;
```

## Step 6: Create a database and user (optional)

Run each statement in the MySQL shell:

```sql
CREATE DATABASE mydatabase CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE USER 'myuser'@'localhost' IDENTIFIED BY 'a-strong-password';
GRANT ALL PRIVILEGES ON mydatabase.* TO 'myuser'@'localhost';
EXIT;
```

> `FLUSH PRIVILEGES` is only needed when you edit the grant tables directly. `CREATE USER`/`GRANT` take effect immediately.

Test the new user:

```bash
mysql -u myuser -p mydatabase
```

## Additional configuration

- Main server config: `/etc/mysql/mysql.conf.d/mysqld.cnf`
- To accept remote connections, change `bind-address = 127.0.0.1` to the server IP (or `0.0.0.0`),
  create a user for the remote host (`'myuser'@'10.0.0.%'`), and open TCP/3306 in the firewall.

Restart after changes:

```bash
sudo systemctl restart mysql
```

## Backup and restore quickies

```bash
# dump one database
mysqldump -u root -p --single-transaction mydatabase > mydatabase.sql
# restore
mysql -u root -p mydatabase < mydatabase.sql
```
