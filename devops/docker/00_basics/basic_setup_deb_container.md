# Docker Setup & Basic Debian Container: Cheat Sheet

Install Docker Engine on Debian/Ubuntu, then practice the core workflow with a plain Debian container:
run, exec, persist data, publish ports, build, and clean up.

Related: [../demystify_docker.md](../demystify_docker.md) (CLI patterns, Compose, scripting), [docker_image_examples.md](docker_image_examples.md),
[../../ansible/05_real_world_examples/docker_install.md](../../ansible/05_real_world_examples/docker_install.md) (same install via Ansible)

---

## Quick vocabulary

* **Image** = read-only template (e.g., `debian:stable-slim`)
* **Container** = running (or stopped) instance of an image
* **Registry** = where images live (Docker Hub, GHCR, ECR)
* **Volume** = Docker-managed persistent storage

---

## Install Docker Engine on Debian / Ubuntu

Docker's own repo is the supported way to get current Docker Engine and the Compose v2 plugin.
These commands work on Debian 12/13. **On Ubuntu, replace `linux/debian` with `linux/ubuntu` in both URLs.**

> **WSL users:** if you run Docker Desktop on Windows, enable *Settings → Resources → WSL integration*
> for your distro instead of installing Docker Engine inside WSL.

* Remove conflicting distro packages (safe if not installed)

```bash
for pkg in docker.io docker-doc docker-compose podman-docker containerd runc; do
  sudo apt-get remove -y "$pkg" 2>/dev/null || true
done
```

* Prereqs & GPG key

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
```

* Add the official Docker repo (deb822 `.sources` format)

```bash
sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

## Install Docker Engine + Compose plugin

```bash
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
docker --version && docker compose version
```

### Post-install (optional but recommended)

Run Docker as non-root. The group change applies to **new** login sessions; `newgrp` applies it to the current shell only:

```bash
sudo usermod -aG docker "$USER"
newgrp docker
```

> **Security note:** membership in the `docker` group is equivalent to root on the host (anyone in it
> can mount `/` into a container). Only add trusted users. For stronger isolation, see
> [rootless mode](https://docs.docker.com/engine/security/rootless/).

Test:

```bash
docker run --rm hello-world
```

**Common fix**: If you see `permission denied` on `/var/run/docker.sock`, log out and back in (or reboot) so group changes apply.

---

## Grab a basic Debian image

```bash
docker pull debian:stable-slim
docker images          # list local images
```

---

## Run a basic Debian container

### Interactive shell (ephemeral)

```bash
docker run --rm -it debian:stable-slim bash
```

Inside the container:

```bash
apt-get update && apt-get install -y iputils-ping curl
exit
```

`--rm` removes the container when it exits, which is great for quick tests.

### Named, reusable container

```bash
docker run -it --name debian-test debian:stable-slim bash
# ... do stuff ...
exit
```

Start it again later:

```bash
docker start -ai debian-test   # -a attach, -i interactive
```

### Detached mode (service style)

```bash
docker run -d --name debian-sleeper debian:stable-slim sleep infinity
```

Exec into a running container:

```bash
docker exec -it debian-sleeper bash
```

Logs & status:

```bash
docker logs debian-sleeper
docker ps
```

---

## Persisting files

### Bind mount a host folder

```bash
mkdir -p ~/docker-playground
# Mount host dir to /work inside the container
docker run --rm -it \
  -v ~/docker-playground:/work \
  --name debian-dev debian:stable-slim bash
```

Files created inside as root will be owned by root on the host. Add `--user "$(id -u):$(id -g)"` to avoid that.

### Named volume (Docker-managed)

```bash
docker volume create debian_data
docker run --rm -it -v debian_data:/data debian:stable-slim bash
docker volume inspect debian_data     # shows where it lives on disk
```

---

## Networking basics

Publish a container port on the host with `-p HOST:CONTAINER`:

```bash
# Simple HTTP server reachable on every host interface
docker run --rm -d --name web -p 8080:8080 python:3.13-slim python -m http.server 8080
curl http://localhost:8080

# Bind to localhost only (not reachable from other machines)
docker run --rm -d --name web-local -p 127.0.0.1:8081:8080 python:3.13-slim python -m http.server 8080
```

> Published ports **bypass `ufw`**: Docker inserts its own iptables rules ahead of ufw's. Bind to
> `127.0.0.1` when a port must not be exposed.

User-defined networks give containers DNS resolution by container name:

```bash
docker network create labnet
docker run -d --name app --network labnet nginx:alpine
docker run --rm --network labnet curlimages/curl -s http://app
```

---

## Build your own minimal Debian image

### Create `Dockerfile`

```dockerfile
FROM debian:stable-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*
CMD ["bash"]
```

### Build & run

```bash
docker build -t my-debian:dev .
docker run --rm -it my-debian:dev
```

---

## Tearing down / cleanup

```bash
# Stop containers (web/web-local were started with --rm, so stopping also removes them)
docker stop debian-sleeper web web-local app || true

# Remove containers and the network
docker rm debian-test debian-sleeper app || true
docker network rm labnet || true

# Remove images (careful)
docker rmi my-debian:dev debian:stable-slim || true

# Remove volumes (data loss in those volumes!)
docker volume rm debian_data || true

# Global cleanup: stopped containers, unused networks, dangling images, build cache
docker system prune -f
# ...also remove ALL images not used by a container (you'll re-pull them later)
docker system prune -a -f
# Volumes are only pruned when you ask explicitly
docker volume prune
```

---

## Handy one-liners

```bash
# List all containers (running + stopped)
docker ps -a

# Jump into the most recently started running container (use sh for Alpine-based images)
docker exec -it "$(docker ps -q | head -n1)" bash

# Copy a file from container to host (and back)
docker cp debian-test:/etc/os-release ./os-release
docker cp ./notes.txt debian-test:/root/

# Inspect a container/network/image; extract one field
docker inspect debian-test | less
docker inspect -f '{{.NetworkSettings.IPAddress}}' debian-sleeper

# Resource usage
docker stats --no-stream

# Disk usage by images/containers/volumes/cache
docker system df
```

---

## Troubleshooting quick hits

* **`permission denied` on `/var/run/docker.sock`** → add your user to the `docker` group, then log out and back in.
* **`no space left on device`** → `docker system df`, then `docker system prune -a` (check what it will delete first!).
* **Internet from container fails** → check the host firewall and DNS; try `--dns 1.1.1.1`. On a VPN, check for overlapping subnets (`docker network inspect bridge`).
* **Container exits immediately** → its main process finished. Check `docker logs <name>`; shell images need `-it` or a long-running command.
* **Timezones** → `-e TZ=America/New_York` (needs `tzdata` in the image), or mount `-v /etc/localtime:/etc/localtime:ro`.

---

## Bonus: minimal Compose

Create `compose.yaml`:

```yaml
services:
  deb:
    image: debian:stable-slim
    container_name: deb-compose
    command: ["sleep", "infinity"]
    volumes:
      - ./work:/work
```

Run:

```bash
docker compose up -d
docker compose exec deb bash
# ...
docker compose down      # remove containers + network (named volumes, if any, need -v)
```

Next: [../demystify_docker.md](../demystify_docker.md) for Compose, image building, and scripting patterns.
