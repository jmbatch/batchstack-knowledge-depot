# Overview of Sockets and TCP States

What sockets are, the TCP state machine, and how to inspect sockets on Linux with `ss`.

## What is a socket?

A socket is a software endpoint for sending and receiving data. A network socket is identified by
an **IP address + port + protocol**, and a TCP connection by the 4-tuple
*(local IP, local port, remote IP, remote port)*.

Two main types:

| Type | Protocol | Properties |
| --- | --- | --- |
| **Stream** (`SOCK_STREAM`) | TCP | Reliable, ordered, connection-oriented; retransmits lost data |
| **Datagram** (`SOCK_DGRAM`) | UDP | Connectionless, no delivery or ordering guarantees; lower overhead (used by SIP/RTP, DNS, VoIP media) |

There are also **Unix domain sockets** (local IPC via a file path, e.g. `/var/run/docker.sock`).

## TCP socket states

| State | Meaning |
| --- | --- |
| **LISTEN** | Server socket waiting for incoming connection requests |
| **SYN-SENT** | Client sent a SYN and is waiting for SYN-ACK |
| **SYN-RECEIVED** | Server received a SYN, sent SYN-ACK, waiting for the final ACK |
| **ESTABLISHED** | Connection open; data flows both ways |
| **FIN-WAIT-1** | This side called close() and sent FIN; waiting for its ACK |
| **FIN-WAIT-2** | Our FIN was ACKed; waiting for the peer's FIN |
| **CLOSE-WAIT** | Peer sent FIN; **our application** hasn't called close() yet |
| **CLOSING** | Both sides sent FIN simultaneously; waiting for ACK (rare) |
| **LAST-ACK** | We received the peer's FIN, then sent our own FIN; waiting for the final ACK |
| **TIME-WAIT** | Active closer waits 2×MSL (60 s on Linux) so stray segments from the old connection die out |
| **CLOSED** | No connection |

## Three-way handshake

```text
Client                                  Server (LISTEN)
  | ---- SYN ------------------------->  |
SYN-SENT                                 |
  | <--- SYN-ACK ----------------------  |
  |                                  SYN-RECEIVED
  | ---- ACK ------------------------->  |
ESTABLISHED                          ESTABLISHED
```

Both sides synchronize initial sequence numbers and agree the connection is open.

## Connection teardown (four-way)

Either side can close first. Here the client is the **active closer**:

```text
Client (active close)                   Server (passive close)
ESTABLISHED                             ESTABLISHED
  | ---- FIN ------------------------->  |
FIN-WAIT-1                           CLOSE-WAIT   (app must now call close())
  | <--- ACK --------------------------  |
FIN-WAIT-2                               |
  | <--- FIN --------------------------  |
  |                                   LAST-ACK
  | ---- ACK ------------------------->  |
TIME-WAIT (2×MSL)                     CLOSED
  |
CLOSED
```

## Inspecting sockets with `ss`

`ss` replaces the older `netstat`.

```bash
ss -tln                     # TCP listening sockets, numeric
ss -uln                     # UDP listening sockets
ss -tlnp                    # ...with owning process (needs sudo for other users' processes)
ss -tan                     # all TCP sockets with state
ss -s                       # summary counts per state
ss -tan state time-wait | wc -l          # count TIME-WAIT sockets
ss -tan state close-wait                 # look for CLOSE-WAIT buildup
ss -tnp '( dport = :5061 or sport = :5061 )'   # filter by port (e.g. SIP-TLS)
ss -x                       # Unix domain sockets
ss -ti                      # TCP internals: RTT, cwnd, retransmits
```

Find what's holding a port:

```bash
sudo ss -tulpn | grep :8080
sudo lsof -i :8080
```

## Practical interpretation

| Symptom | Likely meaning |
| --- | --- |
| Many **CLOSE-WAIT** | The local application isn't closing sockets after the peer hangs up (a bug/leak in **this** host's app) |
| Many **TIME-WAIT** | High connection churn on the side that closes first; usually harmless. Reduce with keep-alive/connection pooling |
| Many **SYN-RECEIVED** | Clients not completing handshakes: SYN flood, or return traffic blocked/asymmetric routing |
| Stuck in **SYN-SENT** | Remote unreachable or SYNs dropped by a firewall (no RST coming back) |
| Connection refused | Nothing in LISTEN on that port (the remote sent RST) |
