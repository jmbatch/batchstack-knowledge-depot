# Compiling SIPp on Debian / Ubuntu

Build SIPp from source with TLS, PCAP media playback, SCTP, and GSL (random distributions).
SIPp uses **CMake** (the old `autogen.sh`/`./configure` build is gone).

Related: [sipp_in_docker.md](sipp_in_docker.md)

> Quick alternative: `sudo apt install sip-tester` installs SIPp from the distro repos (binary name `sipp`),
> usually a release or two behind.

## 1. Install build dependencies

```bash
sudo apt update
sudo apt install -y git build-essential cmake \
  libncurses-dev libssl-dev libpcap-dev libsctp-dev libgsl-dev
```

## 2. Get the source

```bash
git clone https://github.com/SIPp/sipp.git
cd sipp
git checkout "$(git describe --tags --abbrev=0)"   # latest release tag (or pick one from the releases page)
git submodule update --init
```

## 3. Configure and build

```bash
cmake . -DUSE_SSL=1 -DUSE_PCAP=1 -DUSE_SCTP=1 -DUSE_GSL=1
make -j"$(nproc)"
./sipp -v
```

| CMake flag | Enables |
| --- | --- |
| `-DUSE_SSL=1` | SIP over TLS (`-t l1`) |
| `-DUSE_PCAP=1` | RTP playback from PCAP files (`play_pcap_audio`, `-sn uac_pcap`) |
| `-DUSE_SCTP=1` | SIP over SCTP |
| `-DUSE_GSL=1` | Statistical pause distributions |
| `-DTLS_KEY_LOGGING=1` | Write TLS session keys to `$SSLKEYLOGFILE` (for decrypting captures in Wireshark) |

## 4. Install

```bash
sudo install -m 0755 sipp /usr/local/bin/sipp
sipp -v
```

## 5. Allow PCAP playback / low ports without root (optional)

```bash
sudo setcap cap_net_raw,cap_net_bind_service+ep /usr/local/bin/sipp
```

## 6. Smoke test (two terminals)

```bash
# terminal 1: answer calls
sipp -sn uas -i 127.0.0.1 -p 5070

# terminal 2: place 5 calls to it
sipp -sn uac 127.0.0.1:5070 -i 127.0.0.1 -p 5080 -m 5 -r 1
```

Both sides should show 5 successful calls.

## Built-in scenarios

```bash
sipp -sd uac > uac.xml        # dump any built-in to customize
```

| `-sn` | Role |
| --- | --- |
| `uac` | Caller: INVITE, ACK, pause (`-d`), BYE |
| `uas` | Callee: answers and waits for BYE |
| `regexp` | UAC demonstrating regexp/variables |
| `branchc` / `branchs` | Branching examples (client/server) |
| `uac_pcap` | UAC that plays RTP from a PCAP (needs `-DUSE_PCAP=1`) |

There's no built-in OPTIONS or REGISTER scenario. Write those as XML (start from `sipp -sd uac`).

## Update later

```bash
cd sipp && git fetch --tags && git checkout "$(git describe --tags "$(git rev-list --tags --max-count=1)")"
git submodule update --init && cmake . && make -j"$(nproc)" && sudo install -m 0755 sipp /usr/local/bin/sipp
```
