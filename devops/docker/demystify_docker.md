# Docker CLI Basics & Patterns

The commands and patterns you use day to day: running containers, Compose, building lean images,
idempotent run scripts (bash and PowerShell), and debugging.

Related: [00_basics/basic_setup_deb_container.md](00_basics/basic_setup_deb_container.md) (install + first container),
[../../voip/sipp/sipp_in_docker.md](../../voip/sipp/sipp_in_docker.md) (SIPp in containers)

## See what's running

```bash
docker ps            # running containers
docker ps -a         # all containers (stopped too)
docker images        # local images
```

## Pull / build / tag / push

```bash
docker pull nginx:1.27
docker build -t myapp:1.0 .
docker tag myapp:1.0 ghcr.io/you/myapp:1.0
docker login ghcr.io          # GitHub: use a PAT with write:packages
docker push ghcr.io/you/myapp:1.0
```

## Run (create + start) / stop / remove

```bash
docker run --name myapp --rm -d -p 8080:80 myapp:1.0
docker logs -f myapp
docker exec -it myapp sh
docker stop myapp            # --rm means the container is removed once it stops
```

Without `--rm`, stop and remove are two steps: `docker stop myapp && docker rm myapp` (or `docker rm -f myapp`).

## Clean up the junk drawer

```bash
docker image prune           # dangling (untagged) images
docker system prune          # stopped containers, unused networks, dangling images, build cache
docker system prune -a       # ...plus every image not used by a container
docker volume prune          # unused volumes (data loss!)
```

## A long-running service container

* `--restart unless-stopped` brings it back after a crash or reboot.
* `-v` for persistence, `--env-file` for config and secrets.
* **Don't combine `--restart` with `--rm`.** Docker rejects that combination: a container that
  removes itself can't be restarted.

```bash
docker run --name NAME -d \
  -p 8080:8080 \
  -v /host/data:/app/data \
  --env-file .env \
  --restart unless-stopped \
  IMAGE:TAG
```

## Docker Compose

Use Compose (the `docker compose` plugin; the old standalone `docker-compose` v1 is retired) as soon
as you have more than one container, volumes, or long flag lists.

```yaml
# compose.yaml
services:
  myapp:
    image: ghcr.io/you/myapp:1.0
    ports: ["8080:8080"]
    env_file: .env
    volumes:
      - ./data:/app/data
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]  # the image must contain curl
      interval: 10s
      timeout: 3s
      retries: 5
      start_period: 10s
```

### Compose commands

```bash
docker compose up -d
docker compose ps
docker compose logs -f myapp
docker compose exec myapp sh
docker compose pull && docker compose up -d   # update to newer images
docker compose down      # removes containers + network, keeps volumes
docker compose down -v   # also removes named volumes
docker compose config    # render the final merged config (great for debugging)
```

## Build and tag

* Pin versions everywhere (base images, packages, your own tags).
* Use a `.dockerignore` to keep the build context small (`.git`, `.venv`, `node_modules`, `*.log`).
* Multi-stage builds keep the final image lean: build tools stay in the first stage.

```dockerfile
# Dockerfile (multi-stage Python example)
FROM python:3.13-slim AS build
WORKDIR /app
# Install deps into an isolated venv that we can copy as a unit
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

FROM python:3.13-slim
WORKDIR /app
RUN useradd --create-home --uid 10001 app
COPY --from=build /opt/venv /opt/venv
COPY --from=build /app /app
ENV PATH="/opt/venv/bin:$PATH" PYTHONUNBUFFERED=1
USER app
EXPOSE 8080
# slim images have no curl; use Python for the health check
HEALTHCHECK --interval=10s --timeout=3s --retries=5 \
  CMD python -c "import urllib.request,sys; urllib.request.urlopen('http://localhost:8080/health', timeout=2)" || exit 1
CMD ["python", "-m", "myapp"]
```

> Using Poetry? Generate `requirements.txt` with `poetry export -f requirements.txt -o requirements.txt`
> (Poetry 2.x needs the `poetry-plugin-export` plugin), or with uv: `uv export --no-hashes -o requirements.txt`.

## Scripting patterns

### Linux (bash)

```bash
#!/usr/bin/env bash
set -euo pipefail

IMAGE="ghcr.io/you/mytool:1.0"
NAME="mytool"
PORT="8080"
DATA_DIR="${DATA_DIR:-$PWD/data}"
TIMEOUT=60

mkdir -p "$DATA_DIR"

# Pull a known-good tag
docker pull "$IMAGE"

# Replace any existing container (idempotent)
docker rm -f "$NAME" >/dev/null 2>&1 || true

docker run --name "$NAME" -d \
  -p "$PORT:8080" \
  -v "$DATA_DIR:/app/data" \
  --env-file .env \
  --restart unless-stopped \
  "$IMAGE"

# Wait for healthy (only if the image defines a HEALTHCHECK), with a timeout
if [ "$(docker inspect -f '{{if .State.Health}}yes{{end}}' "$NAME")" = "yes" ]; then
  echo "Waiting for $NAME to be healthy..."
  for _ in $(seq "$TIMEOUT"); do
    status="$(docker inspect -f '{{.State.Health.Status}}' "$NAME")"
    [ "$status" = "healthy" ] && break
    [ "$status" = "unhealthy" ] && { docker logs --tail 50 "$NAME"; exit 1; }
    sleep 1
  done
fi

docker logs --since=10s "$NAME"
```

### PowerShell wrapper

```powershell
Param(
  [string]$Image   = "ghcr.io/you/mytool:1.0",
  [string]$Name    = "mytool",
  [string]$Port    = "8080",
  [string]$DataDir = "$PWD\data"
)

New-Item -ItemType Directory -Force -Path $DataDir | Out-Null
docker pull $Image | Out-Null

# Replace any existing container
docker rm -f $Name 2>$null | Out-Null

docker run --name $Name -d `
  -p "${Port}:8080" `
  -v "${DataDir}:/app/data" `
  --env-file .env `
  --restart unless-stopped `
  $Image | Out-Null

# Poll for health (up to 60s) if the image defines a HEALTHCHECK
for ($i = 0; $i -lt 60; $i++) {
  $status = docker inspect -f '{{ if .State.Health }}{{ .State.Health.Status }}{{ end }}' $Name 2>$null
  if (-not $status -or $status -eq "healthy") { break }
  Start-Sleep -Seconds 1
}
docker logs --since 10s $Name
```

## SIPp example

There's no official prebuilt SIPp image, so build one from the SIPp repo first
(see [../../voip/sipp/sipp_in_docker.md](../../voip/sipp/sipp_in_docker.md)). The examples assume it's tagged `sipp`.

### SIPp on Linux (host networking: simplest for SIP/RTP)

```bash
docker run --rm -it --network host sipp \
  -sn uac 10.0.0.5:5060 -r 5 -m 50
```

### SIPp on Windows / macOS (Docker Desktop: no real host networking, so publish ports)

```powershell
# PowerShell uses backticks for line continuation
docker run --rm -it `
  -p 5060:5060/udp `
  -v "${PWD}\scenarios:/scenarios" `
  sipp `
  -sf /scenarios/uac.xml -p 5060 host.docker.internal:5070 -r 5 -m 50
```

* Put scenarios in a bind mount (`-v $PWD/scenarios:/scenarios`) and reference them as `-sf /scenarios/uac.xml`.
* For SIP message logs, mount an output dir and add `-trace_msg -message_file /out/msgs.log`. These are text logs, not PCAPs; capture PCAPs with tcpdump/tshark on the host.
* Every UDP port SIPp uses (signaling `-p`, media `-mp` range) must be published explicitly when not using host networking.

## Reproducibility checklist

1. Always tag (`myapp:1.3.2`, not `latest`).
2. Pin base images and dependencies (no bare `apt-get upgrade` in Dockerfiles).
3. Healthcheck + wait-for-healthy in scripts.
4. Volumes for data, env files for config.
5. Compose for anything non-trivial.
6. Prune regularly, but don't nuke volumes unless you mean it.
7. Multi-arch in CI: `docker buildx build --platform linux/amd64,linux/arm64 -t ghcr.io/you/myapp:1.3.2 --push .`

## Debugging

* Container won't start? `docker logs <name>` then `docker inspect <name> | jq '.[0].State'`.
* Need a shell in a crashing image? Override the entrypoint: `docker run --rm -it --entrypoint sh IMAGE`.
* Network weirdness? `docker exec -it <name> sh`, then install tools: `apk add curl` (Alpine) or `apt-get update && apt-get install -y curl` (Debian). Or attach netshoot: `docker run --rm -it --network container:<name> nicolaka/netshoot`.
* Can't reach a host service from a container on macOS/Windows? Use `host.docker.internal`. On Linux, add `--add-host=host.docker.internal:host-gateway`.
* UDP mapping issues on Windows? You must `-p` map the exact UDP ports you expect.
