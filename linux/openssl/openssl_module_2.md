# Module 2 Lab — Basic TLS Auth with OpenSSL `s_server` / `s_client` (Self‑Signed)

Hands-on lab for Module 2 of the [TLS/PKI curriculum](openssl_intro.md): objectives, steps, expected outputs, and mini-challenges. It stays **OpenSSL-CLI centric** and instrumented so you can *see* what TLS is doing.

Tested with OpenSSL 3.x (`openssl version`).

> Grounding: The commands and flags referenced below are based on OpenSSL’s official `s_server` and `s_client` documentation (options like `-accept`, `-cert`, `-key`, `-www`, `-msg`, `-state`, `-trace`, `-showcerts`, `-servername`, `-cipher`, `-ciphersuites`, etc.).
> The self-signed certificate one-liner used here is also shown in a practical example using `openssl req -x509 -newkey rsa:2048 ... -nodes`. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/) [\[serverfault.com\]](https://serverfault.com/questions/1158935/how-to-use-openssl-s-server)

---

## 1) Objective (what you will prove)

By the end of this module you will be able to:

1. Generate a **self-signed** TLS server certificate and key (leaf cert is its own issuer). [\[serverfault.com\]](https://serverfault.com/questions/1158935/how-to-use-openssl-s-server)

2. Start a toy TLS server with OpenSSL and serve a simple status page. (`s_server -accept … -cert … -key … -www`) [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/), [\[linux.die.net\]](https://linux.die.net/man/1/s_server)

3. Connect with OpenSSL as a TLS client and inspect:
    - negotiated **protocol version** and **cipher suite**
    - presented **certificate chain** (just the leaf in this module)
    - handshake message/flow visibility with `-msg`, `-state`, `-trace` [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)

4. Experiment with constraining TLS versions and cipher selection using `s_client` / `s_server` options (e.g., protocol toggles, cipher lists). [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)

---

## 2) Topology / Setup

**Single machine** is enough:

- “Server” terminal: runs `openssl s_server` listening on **localhost:4433** (OpenSSL default port if you omit `-accept` is 4433; we’ll be explicit). [\[linux.die.net\]](https://linux.die.net/man/1/s_server)
- “Client” terminal: runs `openssl s_client` connecting to **localhost:4433**. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

Create a workspace:

```bash
mkdir -p ~/tls-lab/module2 && cd ~/tls-lab/module2
```

---

## 3) Step A — Generate a self‑signed server cert + key

### Option A1 (fast one‑liner, good for this module)

This creates a new RSA key and a self-signed cert (valid 365 days) without encrypting the private key
(`-noenc`; older OpenSSL spells it `-nodes`). `-subj` and `-addext` skip the interactive prompts and add
a **SAN**, which modern clients check instead of the CN:

```bash
openssl req -x509 -newkey rsa:2048 -keyout key.pem -out cert.pem -days 365 -noenc \
  -subj "/CN=localhost" \
  -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"
```

**What to note:**

- The cert is **self-signed**, so clients won't trust it by default (unless you explicitly trust it).
- Hostname validation isn't the main focus in Module 2, but you'll enable it in Step D.

### Quick inspection (recommended)

Print the certificate to confirm subject/issuer (they’ll match for self-signed):

```bash
openssl x509 -in cert.pem -noout -text | head -n 40
```

(OpenSSL provides extensive X.509 tooling; the official docs include an `x509` manual entry.) [\[docs.openssl.org\]](https://docs.openssl.org/master/man7/x509/)

---

## 4) Step B — Start a TLS server with `openssl s_server`

Open a new terminal in the same directory and run:

```bash
openssl s_server -accept 4433 -cert cert.pem -key key.pem -www -state -msg
```

- `-accept` sets the listening port. [\[linux.die.net\]](https://linux.die.net/man/1/s_server), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)
- `-cert` and `-key` provide the server identity. [\[linux.die.net\]](https://linux.die.net/man/1/s_server), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)
- `-www` makes `s_server` respond with a simple status page (handy for a quick test). [\[linux.die.net\]](https://linux.die.net/man/1/s_server), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)
- `-state` and `-msg` make the handshake observable (state transitions + protocol messages). [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

> Tip: You can swap `-msg` for `-trace` when you want even more verbose tracing; `-trace` is listed among `s_server` options. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)

**Expected server-side behavior:**  
You should see the server start listening and then log handshake activity when the client connects.

---

## 5) Step C — Connect with `openssl s_client` and inspect the handshake

In a second terminal (same directory):

```bash
openssl s_client -connect localhost:4433 -showcerts -state -msg -servername localhost
```

- `-connect host:port` connects to the server. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)
- `-showcerts` prints the certificates the server presented (here: primarily the leaf cert). [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)
- `-state` and `-msg` show connection state transitions and handshake messages. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)
- `-servername` sets SNI in ClientHello. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

**Expected client-side highlights:**

- You should see negotiated **Protocol** and **Cipher** values in the output.
- You will see a **verification error** such as `Verify return code: 18 (self-signed certificate)`. That's expected here: the cert isn't in your system trust store.
- Note that the connection **continues anyway**. `s_client` reports verify errors but doesn't abort unless you add `-verify_return_error`.

---

## 6) Step D — Make it “basic TLS authentication” (trusting the self-signed cert)

Right now, `s_client` can’t validate your self-signed cert unless you tell it to trust it.

Use the server cert as a trust anchor **for this lab run**:

```bash
openssl s_client -connect localhost:4433 -showcerts -servername localhost -CAfile cert.pem
```

OpenSSL `s_client` supports `-CAfile` for trusted cert input. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

**Expected difference:**
`Verify return code: 0 (ok)`: the chain builds to the trusted material you supplied.

Make the client behave like a real one, so it **fails closed** on bad certs and checks the hostname:

```bash
openssl s_client -connect localhost:4433 -servername localhost -CAfile cert.pem \
  -verify_return_error -verify_hostname localhost
```

Try `-verify_hostname example.com` to see a hostname-mismatch failure (`Verify return code: 62 (hostname mismatch)`).

---

## 7) Step E — Cipher suites & protocol version experiments (core learning)

### E1) Force TLS 1.2 vs TLS 1.3 from the client

`openssl s_client` offers protocol toggles such as `-tls1_2` and `-tls1_3`. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

Try TLS 1.2:

```bash
openssl s_client -connect localhost:4433 -tls1_2 -servername localhost -CAfile cert.pem
```

Then TLS 1.3:

```bash
openssl s_client -connect localhost:4433 -tls1_3 -servername localhost -CAfile cert.pem
```

Compare:

- negotiated protocol
- cipher naming (TLS 1.3 cipher suite names typically look different from TLS 1.2)

### E2) Constrain cipher selection from the client

`s_client` includes options to specify ciphers (TLS ≤1.2 uses `-cipher`; TLS 1.3 uses `-ciphersuites`). Both options appear in the `s_client` option list. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

Example patterns to explore (pick ones your build supports):

```bash
# TLS 1.2-style cipher selection
openssl s_client -connect localhost:4433 -tls1_2 -cipher 'ECDHE+AESGCM' -servername localhost -CAfile cert.pem

# TLS 1.3-style cipher suite selection
openssl s_client -connect localhost:4433 -tls1_3 -ciphersuites 'TLS_AES_128_GCM_SHA256' -servername localhost -CAfile cert.pem
```

### E3) Client vs server cipher preference

By default, cipher negotiation depends on client/server behavior. OpenSSL `s_server` supports `-serverpref`.
A well-known explanation: `-serverpref` activates server cipher preference behavior (via `SSL_OP_CIPHER_SERVER_PREFERENCE`). [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/) [\[stackoverflow.com\]](https://stackoverflow.com/questions/2113009/openssl-server-cipher-selection)

Restart the server with:

```bash
openssl s_server -accept 4433 -cert cert.pem -key key.pem -www -serverpref
```

Then connect again with a client cipher list (TLS 1.2 is usually the easiest place to see preference effects).

---

## 8) Observability upgrade (optional but powerful): key logging

Both `s_client` and `s_server` list a `-keylogfile` option. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/), [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)

Example:

```bash
openssl s_client -connect localhost:4433 -servername localhost -CAfile cert.pem -keylogfile keys.log
```

This is useful if later you want to decrypt captures in a packet analyzer (not required in Module 2, but it’s a strong debugging technique). The `-keylogfile` option is explicitly present in the official option list. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)

---

## 9) Checkpoints (how you know you succeeded)

- ✅ **Checkpoint 1:** Server starts and listens on 4433 with your cert/key. (`s_server -accept … -cert … -key …`)
- ✅ **Checkpoint 2:** Client connects and you see handshake output with `-state`/`-msg`.
- ✅ **Checkpoint 3:** Client prints server certificate(s) with `-showcerts`.
- ✅ **Checkpoint 4:** Verification succeeds when you add `-CAfile cert.pem`.
- ✅ **Checkpoint 5:** You can force TLS 1.2 vs 1.3 and observe changes.

---

## 10) Mini‑Challenges (recommended sequence)

1. **Break trust intentionally:** connect *without* `-CAfile` and note the verify failure vs success with `-CAfile`. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)
2. **Protocol mismatch:** start server allowing only one protocol (explore server flags like `-no_tls1_3` etc. listed in `s_server` options) and see client failures/success. [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/)
3. **Cipher mismatch:** constrain client to a narrow cipher list and observe handshake failure if there’s no overlap. (`-cipher` / `-ciphersuites`) [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_client/)
4. **Preference effect:** compare outcomes with and without `-serverpref` (TLS 1.2 is best for this exercise). [\[docs.openssl.org\]](https://docs.openssl.org/master/man1/openssl-s_server/), [\[stackoverflow.com\]](https://stackoverflow.com/questions/2113009/openssl-server-cipher-selection)

---

## 11) Expected output guide

What to look for in `s_client` output:

| Line | Meaning |
| --- | --- |
| `depth=0 CN = localhost` | The certificate chain as verified (depth 0 = leaf) |
| `verify error:num=18:self-signed certificate` | Untrusted self-signed cert (fixed with `-CAfile`) |
| `Certificate chain` / `s:` and `i:` lines | Subject and issuer of each presented cert (identical for self-signed) |
| `New, TLSv1.3, Cipher is TLS_AES_256_GCM_SHA384` | Negotiated protocol and cipher suite |
| `Negotiated TLS1.3 group: X25519MLKEM768` (or `Server Temp Key: X25519`) | Key-exchange group. OpenSSL 3.5+ prefers the post-quantum hybrid X25519MLKEM768 |
| `Verify return code: 0 (ok)` | Chain validated against your trust anchors |

Exit an interactive `s_client` session with `Ctrl-C`, or send `Q` + Enter. For scripts, pipe input
so it exits right away: `echo | openssl s_client -connect localhost:4433 -brief`.

Next: [Module 3+ in the syllabus](openssl_intro.md), plus the full CA lab in [../../netops/tls/tls_overview.md](../../netops/tls/tls_overview.md).
