# Docker Image Examples

Useful public images for labs and troubleshooting, and when to reach for each.
Pin a specific tag (or digest) for anything you depend on, because `latest` moves.

| Image (example tag) | Base | Purpose / when to use | Notable tools | Notes |
| --- | --- | --- | --- | --- |
| `python:3.13-slim` | Debian slim (also full Debian and `-alpine` variants) | Run/build Python apps with a consistent runtime | CPython, stdlib, pip | Official image (docker-library/python) |
| `nicolaka/netshoot` | Alpine | Deep network troubleshooting (Docker/K8s) | tcpdump, tshark/termshark, iperf3, mtr, iproute2, nftables/iptables, curl, httpie, socat, nmap, drill, jq, scapy, grpcurl | README lists the full package set and use cases |
| `wbitt/network-multitool` | Alpine (minimal/extra), Fedora variants | General "kitchen-sink" net toolbox with HTTP(S) endpoints | ping, dig, ip, traceroute/mtr, tcpdump, curl/wget, jq, nginx (extra tag adds iperf3, tshark, nmap, ssh, DB clients) | Ships a small nginx so the container stays up |
| `curlimages/curl` | Alpine | Scriptable HTTP(S) requests in CI and debugging | curl | Official curl image |
| `networkstatic/iperf3` | Ubuntu | Point-to-point bandwidth testing | iperf3 | Community image; netshoot also has iperf3 |
| `debian:stable-slim` | Debian slim | Minimal, reproducible base for apt-driven labs or apps | apt, coreutils, bash | Good baseline for custom images |
| `alpine` | Alpine (musl) | Ultra-minimal base; fast pulls | apk, busybox | musl vs glibc differences can bite when porting apps |

## Quick usage

```bash
# Troubleshoot from inside another container's network namespace
docker run --rm -it --network container:<target> nicolaka/netshoot

# ...or on the host network
docker run --rm -it --network host nicolaka/netshoot

# One-off HTTP request
docker run --rm curlimages/curl -sI https://example.com

# iperf3 server on the host network (run the client elsewhere with -c <host>)
docker run --rm -it --network host networkstatic/iperf3 -s
```

## Picking a base image

| Base | Approx size | libc | Pick it when |
| --- | --- | --- | --- |
| `debian:stable-slim` | ~30 MB | glibc | Default choice; broad compatibility |
| `ubuntu:24.04` | ~30 MB | glibc | You need Ubuntu packages/PPAs |
| `alpine` | ~4 MB | musl | Tiny images; static binaries; watch for musl quirks (DNS, Python wheels) |
| `gcr.io/distroless/*` | very small | glibc | Production runtime images with no shell or package manager |
| `scratch` | 0 | none | Fully static binaries (Go, Rust) |
