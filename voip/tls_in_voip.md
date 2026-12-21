# TLS in VoIP: SIP, SRTP, and RTP Proxies

How TLS secures SIP signaling, how SRTP keys are exchanged, common carrier/SBC TLS failures, and a Kamailio + SIPp lab.

Related: [../netops/tls/tls_overview.md](../netops/tls/tls_overview.md) (build a CA chain), [asterisk/installing_asterisk_deb.md](asterisk/installing_asterisk_deb.md)

## 1. TLS usage in VoIP

- **Signaling Security**: SIP over TLS protects SIP messages from interception and tampering
- **Media Security**: Often combined with SRTP (Secure RTP) for encrypting voice streams, SRTP keys are exchanged either:
  - in SDP using **SDES** (`a=crypto:` lines, RFC 4568). The keys travel in the SIP message, so this is only safe over TLS
  - via **DTLS-SRTP** (RFC 5763/5764; mandatory in WebRTC) or **ZRTP** (RFC 6189), which negotiate keys in the media path
- **Compliance**: many providers and regulated environments (e.g. healthcare) require TLS + SRTP

## 2. TLS Certificates in the context of SIP

- The certificate's **Subject Alternative Name (SAN)** must match the SIP domain or host the peer connects to (RFC 5922). Many SIP stacks still fall back to the CN
- Self-signed certs are common in lab/testing but for interop, publicly trusted CA is preferred
- SIP proxies often use intermediate chains
- Without the full chain, handshakes usually fail with `certificate unknown` or `unknown ca` alerts
- **Client certs**: used for mutual TLS (mTLS) between SBCs/carriers. The cert needs the `clientAuth` EKU

## 3. SIP-TLS Negotiation Flow

- **Transport**: SIP over TLS runs on TCP port **5061** by default (`sips:` URIs or `;transport=tls`)
- **TLS Handshake**: server presents its cert → client validates chain + name → session keys established
- **SIP REGISTER/INVITE** happens inside the TLS tunnel
- **SDP exchange** may include SRTP keying info
- **Media**: an RTP proxy (rtpengine, or Asterisk itself as a B2BUA) relays SRTP as-is, or terminates and re-encrypts it (e.g. bridging WebRTC DTLS-SRTP to SDES-SRTP or plain RTP)

## 4. Common TLS issues in VoIP

| Problem                | Cause                                                                                                  | Symptom                                        |
| ---------------------- | ------------------------------------------------------------------------------------------------------ | ---------------------------------------------- |
| ❌ Missing intermediate | Server cert not bundled with intermediate                                                              | Remote UA/SBC refuses TLS connection           |
| ❌ Expired cert         | Obvious, but easy to miss                                                                              | INVITE/REGISTER fails, TLS handshake errors    |
| ❌ Wrong CN/SAN         | CN is `server.local` but carrier expects `sip.carrier.com`                                             | TLS handshake aborts                           |
| ❌ Cipher mismatch      | Carrier only allows modern ciphers (TLS 1.2+ ECDHE), but your Asterisk/Kamailio is using outdated ones | “handshake failure”                            |
| ❌ Self-signed cert     | Fine in lab, but carriers won’t trust                                                                  | TLS session rejected unless you preload rootCA |
| ❌ MTLS not set         | Carrier expects client certificate for authentication                                                  | “unknown\_ca” or “certificate required”        |

## 5. OpenSSL Cheatsheet for SIP TLS Debugging

### Check SIP-TLS Connection

```bash
openssl s_client -connect sip.example.com:5061 -servername sip.example.com
```

- `-servername` is Server Name Indication (SNI) which is important if the server hosts multiple SIP domains
- Look for:
  - `Verify return code: 0 (ok)` = trust is valid
  - Cipher chosen (to check for mismatches)

### Test Specific Cipher

```bash
# TLS 1.2 cipher
openssl s_client -connect sip.example.com:5061 -servername sip.example.com -tls1_2 -cipher ECDHE-RSA-AES256-GCM-SHA384
# TLS 1.3 suite
openssl s_client -connect sip.example.com:5061 -servername sip.example.com -tls1_3 -ciphersuites TLS_AES_256_GCM_SHA384
```

### Show cert chain from Remote SIP Server

```bash
openssl s_client -connect sip.example.com:5061 -servername sip.example.com -showcerts </dev/null
```

### Present a client certificate (mTLS)

```bash
openssl s_client -connect sip.example.com:5061 -servername sip.example.com \
  -cert client.crt -key client.key -CAfile carrier-ca.crt
```

### Verify your own fullchain

```bash
openssl verify -CAfile rootCA.crt -untrusted intermediate.crt server.crt
```

## 6. Practical Lab Exercise (SIP over TLS)

You can simulate SIP/TLS locally with SIPp + Kamailio + OpenSSL

1. Generate a test CA and server cert
   (follow section 4 of [../netops/tls/tls_overview.md](../netops/tls/tls_overview.md) with `SRV_CN=sip.localdomain`)

2. Enable TLS in `kamailio.cfg` (core settings plus the `tls` module):

    ```cfg
    enable_tls=yes
    listen=tls:0.0.0.0:5061

    loadmodule "tls.so"
    modparam("tls", "config", "/etc/kamailio/tls.cfg")
    ```

3. Set the TLS profiles in `/etc/kamailio/tls.cfg`:

    ```ini
    [server:default]
    method = TLSv1.2+
    verify_certificate = no        ; set to yes + require_certificate = yes for mTLS
    require_certificate = no
    private_key = /etc/kamailio/tls/server.key
    certificate = /etc/kamailio/tls/fullchain.crt
    ca_list = /etc/kamailio/tls/rootCA.crt

    [client:default]
    method = TLSv1.2+
    verify_certificate = yes
    ca_list = /etc/kamailio/tls/rootCA.crt
    ```

    Restart Kamailio and check: `kamcmd tls.info` / `kamcmd tls.list`.

4. Test with SIPp over TLS (`-t l1`; SIPp must be built with TLS support):

    ```bash
    sipp sip.localdomain:5061 -t l1 -sf uac_register.xml -s 1001 -au 1001 -ap password -m 1 -trace_err
    ```

5. Debug with OpenSSL:

    ```bash
    openssl s_client -connect sip.localdomain:5061 -servername sip.localdomain \
      -CAfile rootCA.crt -verify_return_error -verify_hostname sip.localdomain
    ```

## 7. What we've covered

- How VoIP software actually consumes certificates
- concept of the fullchain
- Reproducing exact TLS failures with OpenSSL
- How SRTP fits in with TLS
