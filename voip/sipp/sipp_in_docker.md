# Running SIPp in Docker

Build a SIPp image and run UAC/UAS tests from containers.

Related: [compiling_sipp_deb.md](compiling_sipp_deb.md) (native build), [../../devops/docker/demystify_docker.md](../../devops/docker/demystify_docker.md)

> SIPp doesn't publish an official prebuilt image. Build one from the SIPp repo (Option A, the
> project's own Dockerfile), or use the small Debian Dockerfile below (Option B).

## Option A: the SIPp project's Dockerfile (static Alpine build)

```bash
git clone https://github.com/SIPp/sipp.git && cd sipp
git submodule update --init
docker build -t sipp -f docker/Dockerfile .                 # add --build-arg FULL=1 for SCTP etc.
docker run --rm sipp sipp -v
```

There's also `docker/Dockerfile.debian` (dynamic build, supports wolfSSL).

## Option B: your own Debian-based Dockerfile

```dockerfile
FROM debian:stable-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates git build-essential cmake \
      libncurses-dev libssl-dev libpcap-dev libsctp-dev libgsl-dev \
 && rm -rf /var/lib/apt/lists/*
ARG SIPP_VERSION=v3.8.1
RUN git clone --branch "$SIPP_VERSION" --depth 1 --recurse-submodules https://github.com/SIPp/sipp.git /src
WORKDIR /src
RUN cmake . -DUSE_SSL=1 -DUSE_PCAP=1 -DUSE_SCTP=1 -DUSE_GSL=1 && make -j"$(nproc)"

FROM debian:stable-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      libncurses6 libssl3t64 libpcap0.8t64 libsctp1 libgsl28 \
 && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/sipp /usr/local/bin/sipp
WORKDIR /scenarios
ENTRYPOINT ["sipp"]
```

> Runtime library package names change between Debian releases (e.g. `libssl3` on Debian 12,
> `libssl3t64` on Debian 13). If the second stage fails, run `ldd /src/sipp` in the build stage to
> see what's needed. Check <https://github.com/SIPp/sipp/releases> for the latest tag.

```bash
docker build -t sipp .
docker run --rm sipp -v
```

The examples below assume an image tagged `sipp` **with `sipp` as its entrypoint** (Option B).
For the Option A image, put `sipp` after the image name: `docker run --rm sipp sipp -sn uac ...`.

## Networking: the important part

SIP puts IP addresses and ports **inside** messages (Via, Contact, SDP), so NAT between SIPp and the
target causes confusing failures.

- **Linux:** use `--network host`. SIPp then binds to real host addresses, and no port mapping is needed.
- **Docker Desktop (Windows/macOS):** there's no real host networking. Publish every port SIPp uses
  (signaling `-p`, media `-mp` range) and set `-i` to an address the target can reach.

## Run a UAC (call generator)

```bash
docker run -it --rm --network host sipp \
  -sn uac 192.168.1.100:5060 -m 10 -r 2
```

- `-it`: SIPp's live statistics screen needs a TTY.
- `--rm`: remove the container when SIPp exits.
- `-sn uac`: built-in UAC scenario (INVITE → ACK → pause → BYE).
- `-m 10 -r 2`: 10 calls total at 2 calls per second.

## Run a UAS (answering side)

```bash
docker run -it --rm --network host sipp -sn uas -p 5060
```

## Custom scenarios

Mount a directory with your XML (and CSV) files and reference them with `-sf`:

```bash
docker run -it --rm --network host \
  -v "$PWD/scenarios:/scenarios" \
  sipp -sf /scenarios/my_uac.xml -s 1001 192.168.1.100:5060 -m 1
```

Start a custom scenario from a built-in one: `docker run --rm sipp -sd uac > scenarios/my_uac.xml`.

## Logs and traces

Write SIPp's logs into a mounted directory (paths are inside the container):

```bash
mkdir -p logs
docker run -it --rm --network host \
  -v "$PWD/logs:/logs" \
  sipp -sn uac 192.168.1.100:5060 -m 10 \
  -trace_msg -message_file /logs/messages.log \
  -trace_err -error_file /logs/errors.log \
  -trace_stat -stf /logs/stats.csv
ls logs/
```

For packet captures, run `tcpdump`/`tshark` on the host (or in a `nicolaka/netshoot` container sharing the network).

## Non-interactive runs (CI, scripts)

```bash
docker run --rm --network host sipp -sn uac 192.168.1.100:5060 -m 50 -r 5 -bg -trace_err   # -bg: background mode, no screen
# Exit code: 0 = all calls succeeded, 1 = at least one failed
```
