# nmap for VoIP

Use nmap to check what a SIP, RTP or TLS endpoint exposes. Typical uses: auditing your own PBX or SBC, confirming firewall rules, and checking TLS settings on 5061.

> **Only scan systems you own or are authorized to test.** Scanning other people's SIP services can break laws and provider terms. Some SIP scripts send REGISTER/INVITE traffic that a live PBX will log, rate-limit or ban (fail2ban, `pike`, SBC policy).

## Install

```bash
sudo apt install -y nmap          # Debian/Ubuntu
sudo dnf install -y nmap          # RHEL/Fedora
nmap --version
ls /usr/share/nmap/scripts | grep -E '^(sip|ssl|stun|rtsp)'   # VoIP-relevant NSE scripts
```

UDP scans and most script scans need root (raw sockets), so the examples use `sudo`.

## Ports to know

| Port | Proto | Service |
| --- | --- | --- |
| 5060 | UDP/TCP | SIP |
| 5061 | TCP | SIP over TLS (SIPS) |
| 5080, 5062+ | UDP/TCP | Common alternate SIP ports (FreeSWITCH external profile uses 5080) |
| 3478 / 5349 | UDP/TCP | STUN/TURN, and TURN over TLS |
| 8088 / 8089 | TCP | Asterisk HTTP / HTTPS (ARI, WebSocket for WebRTC) |
| 5038 | TCP | Asterisk AMI (should never be internet-facing) |
| 10000–20000 | UDP | Typical RTP range (Asterisk default in `rtp.conf`) |

## Discovery

```bash
# Is SIP listening? UDP and TCP in one run
sudo nmap -sU -sS -p U:5060,5080,T:5060,5061,5080 <TARGET>

# Identify the SIP stack (version detection sends an OPTIONS probe)
sudo nmap -sU -sV -p 5060 <TARGET>

# Sweep a subnet for SIP quickly (UDP is slow; cut retries)
sudo nmap -sU -p 5060 --open --max-retries 1 -T4 192.0.2.0/24
```

Reading UDP results:

- `open`: the host answered on the port, so a SIP stack is there.
- `open|filtered`: no answer. Either a firewall dropped the probe, or the service ignored it. Many SBCs ignore unknown sources on purpose. Running `-sV` or a SIP script sends a real request and usually settles it.
- `closed`: the host returned ICMP port-unreachable, so nothing is listening.

## SIP NSE scripts

```bash
# Which methods does it allow? (sends OPTIONS, reads the Allow header)
sudo nmap -sU -p 5060 --script sip-methods <TARGET>

# Same over TCP
sudo nmap -sS -p 5060 --script sip-methods <TARGET>

# Audit whether extensions can be enumerated (REGISTER responses differ for valid vs invalid users)
sudo nmap -sU -p 5060 --script sip-enum-users \
  --script-args 'sip-enum-users.minext=100,sip-enum-users.maxext=199' <TARGET>

# Use a wordlist of usernames instead of a numeric range
sudo nmap -sU -p 5060 --script sip-enum-users \
  --script-args 'sip-enum-users.users=true,sip-enum-users.userslist=users.txt' <TARGET>
```

`sip-enum-users` arguments: `minext` and `maxext` set the numeric range, `padding` zero-pads extensions (e.g. `padding=4` → `0100`), `users=true` switches to a wordlist, and `userslist` names that file.

If enumeration succeeds against your own PBX, fix it rather than just noting it:

- Asterisk/PJSIP: set `alwaysauthreject=yes` in `[global]` of `pjsip.conf`. This is the default in recent versions; confirm it hasn't been turned off.
- Kamailio/OpenSIPS: send the same `401`/`403` whether the user exists or not.
- Add rate limiting (`pike`, fail2ban) so a scan gets banned quickly.

The other SIP scripts in the NSE library (`sip-brute`, `sip-call-spoof`) are intrusive. Leave them for a scoped penetration test.

## TLS on 5061

```bash
# Certificate: subject, SANs, issuer, validity
sudo nmap -sS -p 5061 --script ssl-cert <TARGET>

# Protocol versions and cipher suites, graded A–F
sudo nmap -sS -sV -p 5061 --script ssl-enum-ciphers <TARGET>
```

Adding `-sV` makes the SSL scripts run on any port where TLS is detected, so they also work on non-standard ports (e.g. TLS on 5081). For a full handshake view including the chain, use `openssl s_client` instead. See [../../netops/tls/tls_overview.md](../../netops/tls/tls_overview.md) and [../tls_in_voip.md](../tls_in_voip.md).

## STUN/TURN and the rest of the edge

```bash
# STUN server present? Reports the mapped (public) address it sees
sudo nmap -sU -p 3478 --script stun-info,stun-version <TARGET>

# Management interfaces that should NOT be reachable from outside
sudo nmap -sS -p 5038,8088,8089,22 <TARGET>
```

## Exposure checklist (your own PBX, from outside)

1. Run the discovery scan from a host *outside* your network, e.g. a cheap VPS.
2. SIP should be reachable only from your trunk provider's IPs (allow-list). If it answers everyone, tighten the firewall or SBC ACLs.
3. 5038 (AMI) and 8088 (HTTP) should be `filtered` from outside.
4. `sip-enum-users` should not be able to tell valid extensions from invalid ones.
5. `ssl-enum-ciphers` on 5061 should show TLS 1.2+ only and no grade below A.
6. Don't try to port-scan the RTP range. UDP results there are almost all `open|filtered` and mean nothing. Instead, check the firewall rule, and watch a real call's media in sngrep or tshark.

## Output and performance tips

```bash
-oA scans/pbx-$(date +%F)   # save normal, XML and grepable output together
--reason                    # show why a port got its state
-Pn                         # skip host discovery (hosts that drop ping)
--max-retries 1 -T4         # faster UDP; may miss slow/rate-limited hosts
-v / -d                     # more detail; press space during a scan for progress
```

## See also

- [tools_quick_reference.md](tools_quick_reference.md): quick commands for the other VoIP tools
- [Nmap NSE script docs](https://nmap.org/nsedoc/): authoritative argument lists (search `sip-`)
