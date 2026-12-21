# ufw Basics

Uncomplicated Firewall: a friendly front end for nftables/iptables on Debian/Ubuntu.

> **Remote server? Allow SSH before you enable ufw**, or you'll cut off your own session.
> Also note that Docker-published ports bypass ufw (Docker inserts its own rules first).

## 1. Install

```bash
sudo apt update
sudo apt install -y ufw
```

## 2. Set default policies

Deny all incoming, allow all outgoing:

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

## 3. Allow essential services

### SSH

```bash
sudo ufw allow OpenSSH          # app profile (port 22/tcp)
# or rate-limit SSH (blocks IPs with 6+ connections in 30s)
sudo ufw limit OpenSSH
# custom port
sudo ufw allow 2222/tcp
```

### HTTP/HTTPS (if hosting web services)

```bash
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
# or: sudo ufw allow 'Nginx Full'   (see: sudo ufw app list)
```

### Local network only

```bash
sudo ufw allow from 192.168.0.0/16
# a single port from a subnet only
sudo ufw allow from 10.0.0.0/24 to any port 3306 proto tcp
```

### VoIP examples

```bash
sudo ufw allow 5060/udp                 # SIP over UDP
sudo ufw allow 5061/tcp                 # SIP over TLS
sudo ufw allow 10000:20000/udp          # RTP range (match rtp.conf / rtpengine config)
```

## 4. Enable logging (low verbosity to avoid flooding logs)

```bash
sudo ufw logging low
# logs go to /var/log/ufw.log (or journalctl -k | grep UFW)
```

## 5. Enable ufw

```bash
sudo ufw enable
```

## 6. Status check

```bash
sudo ufw status verbose
sudo ufw status numbered
```

## Managing rules

```bash
sudo ufw delete 3                  # delete by number (from 'status numbered')
sudo ufw delete allow 80/tcp       # delete by rule
sudo ufw deny from 203.0.113.50    # block an IP
sudo ufw insert 1 deny from 203.0.113.0/24   # put a rule first (rules match top-down)
sudo ufw disable                   # turn off (rules kept)
sudo ufw reset                     # remove all rules and disable
sudo ufw app list                  # profiles from /etc/ufw/applications.d
```
