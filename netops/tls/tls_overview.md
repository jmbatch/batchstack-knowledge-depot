# TLS Overview

Core TLS concepts, the handshake (TLS 1.2 vs 1.3), an OpenSSL cheat sheet, and a tested lab that builds
a root → intermediate → server chain and serves it.

Related: [../../linux/openssl/openssl_intro.md](../../linux/openssl/openssl_intro.md) (labs curriculum),
[../../voip/tls_in_voip.md](../../voip/tls_in_voip.md) (SIP/SRTP)

## 1. Core concepts

### Keys

- **Private key**: secret, never shared. Used to **sign** (and, in legacy RSA key exchange, to decrypt).
- **Public key**: derived from the private key and shared openly. Used to **verify signatures** (and, in legacy RSA key exchange, to encrypt).

In modern TLS (ECDHE key exchange, all of TLS 1.3) the server's key is used **only for signing**: it proves
the server owns the certificate. The session keys come from an ephemeral Diffie-Hellman exchange.

### Certificates

A certificate (X.509) is essentially a **public key + identity metadata**, digitally signed by a Certificate Authority (CA):

- Subject (e.g. `CN=www.example.com`) and **Subject Alternative Names (SANs)**. Clients match the hostname against the SANs.
- Issuer (who signed it)
- Validity period (notBefore / notAfter)
- Extensions: key usage, extended key usage (`serverAuth`, `clientAuth`), basic constraints (is it a CA?)

The private key is a separate file and never leaves your control.

### Chain of trust

- **Root CA**: self-signed, top-level authority, pre-installed in OS/browser trust stores (e.g. ISRG Root X1 for Let's Encrypt, DigiCert roots).
- **Intermediate CA**: signed by the root, so the root key can stay offline.
- **Leaf / server certificate**: signed by an intermediate; what the server presents.
- The client builds and validates `server cert → intermediate(s) → trusted root`.
- **The server must send its intermediate(s)**. Clients have the roots, but often not the intermediates. "Missing intermediate" is the #1 real-world TLS failure.

## 2. TLS handshake

### TLS 1.3 (one round trip)

1. **ClientHello**: supported versions, cipher suites, and a **key share** (client's ephemeral ECDHE public key), plus SNI (the hostname).
2. **ServerHello**: chosen version, cipher, and the server's key share. Both sides now derive handshake keys.
3. **Encrypted from here on:** the server sends `EncryptedExtensions`, `Certificate`, `CertificateVerify` (a signature proving it holds the private key), and `Finished`.
4. **Client verifies** the chain against its trust store, checks the hostname against the SANs and the signature, then sends `Finished`.
5. **Application data** flows, encrypted with symmetric keys (AES-GCM or ChaCha20-Poly1305).

### TLS 1.2 differences

- Two round trips; the certificate is sent **in the clear**.
- Separate `ServerKeyExchange` / `ClientKeyExchange` messages.
- Allowed static **RSA key exchange** (client encrypts the pre-master secret with the server's public key), which has no forward secrecy. TLS 1.3 removed it.
- Cipher suite names encode key exchange + auth + cipher + MAC (`ECDHE-RSA-AES256-GCM-SHA384`). TLS 1.3 names only the AEAD + hash (`TLS_AES_256_GCM_SHA384`).

## 3. OpenSSL basics / cheat sheet

```bash
# Generate a private key (EC P-256 is modern and fast; RSA 2048+ for compatibility)
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out server.key
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out server-rsa.key

# Create a Certificate Signing Request (CSR) with a SAN, non-interactively
openssl req -new -key server.key -out server.csr \
  -subj "/CN=www.example.com" -addext "subjectAltName=DNS:www.example.com,DNS:example.com"

# Self-signed certificate (one step: key + cert)
openssl req -x509 -newkey rsa:2048 -noenc -keyout server.key -out server.crt -days 365 \
  -subj "/CN=localhost" -addext "subjectAltName=DNS:localhost,IP:127.0.0.1"

# Inspect a certificate / CSR / key
openssl x509 -in server.crt -noout -text
openssl x509 -in server.crt -noout -subject -issuer -dates -ext subjectAltName
openssl req  -in server.csr -noout -text
openssl pkey -in server.key -noout -text

# Do the key and cert match? (the two hashes must be identical)
openssl x509 -in server.crt -noout -pubkey | openssl sha256
openssl pkey -in server.key -pubout       | openssl sha256

# Test a TLS connection (host:port, plus SNI)
openssl s_client -connect example.com:443 -servername example.com
echo | openssl s_client -connect example.com:443 -servername example.com -brief   # one-line summary

# Show the chain the server sends
echo | openssl s_client -connect example.com:443 -servername example.com -showcerts

# Expiry date of a remote cert
echo | openssl s_client -connect example.com:443 -servername example.com 2>/dev/null \
  | openssl x509 -noout -enddate

# Verify a chain (trusted root + untrusted intermediates)
openssl verify -CAfile rootCA.crt -untrusted intermediate.crt server.crt

# Format conversions
openssl x509 -in cert.pem -outform der -out cert.der                       # PEM → DER
openssl pkcs12 -export -inkey server.key -in server.crt -certfile intermediate.crt -out server.p12   # → PFX
openssl pkcs12 -in server.p12 -noenc -out everything.pem                    # PFX → PEM
```

## 4. Practical exercise: build a CA chain locally

Tested with OpenSSL 3.x. Run it in an empty directory. The extension files are written separately
so the script also works in shells without process substitution.

```bash
# ===== Vars you can tweak =====
ROOT_DN='/C=US/O=BatchStack Lab/CN=BatchStack Root CA'
INT_DN='/C=US/O=BatchStack Lab/CN=BatchStack Intermediate CA'
SRV_CN='asterisk.local'    # your server's FQDN
DAYS_ROOT=3650             # ~10 years
DAYS_INT=1825              # ~5 years
DAYS_SRV=398               # public CAs cap at 398 days today (shrinking toward 47 by 2029); a private lab CA can choose

# ===== (A) ROOT CA (self-signed) =====
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -out rootCA.key
openssl req -x509 -new -key rootCA.key -sha384 -days "$DAYS_ROOT" \
  -subj "$ROOT_DN" -out rootCA.crt \
  -addext "basicConstraints=critical,CA:true" \
  -addext "keyUsage=critical,keyCertSign,cRLSign" \
  -addext "subjectKeyIdentifier=hash"

# ===== (B) INTERMEDIATE CA (signed by root) =====
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out intermediate.key
openssl req -new -key intermediate.key -subj "$INT_DN" -out intermediate.csr

cat > intermediate.ext <<EOF
basicConstraints=critical,CA:true,pathlen:0
keyUsage=critical,keyCertSign,cRLSign
authorityKeyIdentifier=keyid,issuer
subjectKeyIdentifier=hash
EOF
openssl x509 -req -in intermediate.csr -CA rootCA.crt -CAkey rootCA.key -CAcreateserial \
  -out intermediate.crt -days "$DAYS_INT" -sha384 -extfile intermediate.ext

# ===== (C) SERVER cert (signed by intermediate) =====
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out server.key
openssl req -new -key server.key -subj "/CN=${SRV_CN}" -out server.csr

cat > server.ext <<EOF
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:${SRV_CN}
authorityKeyIdentifier=keyid,issuer
subjectKeyIdentifier=hash
EOF
openssl x509 -req -in server.csr -CA intermediate.crt -CAkey intermediate.key -CAcreateserial \
  -out server.crt -days "$DAYS_SRV" -sha256 -extfile server.ext

# ===== (D) Build the bundle apps load (leaf first, then intermediate; NO root) =====
cat server.crt intermediate.crt > fullchain.crt

# ===== (E) Verify =====
openssl verify -CAfile rootCA.crt -untrusted intermediate.crt server.crt
# server.crt: OK
```

> RSA server keys need `keyUsage=digitalSignature,keyEncipherment` if you want to allow TLS 1.2 static-RSA
> key exchange; EC keys only need `digitalSignature`.

## 5. Test with a local server

`s_server -cert` loads only the **first** certificate in the file. Pass intermediates with `-cert_chain`
(real servers like nginx/Asterisk/Kamailio read the whole `fullchain.crt`):

```bash
# Terminal 1: TLS server presenting leaf + intermediate
openssl s_server -accept 8443 -key server.key -cert server.crt -cert_chain intermediate.crt -www

# Terminal 2: client that trusts only the root, checks the hostname, and fails closed
openssl s_client -connect localhost:8443 -servername asterisk.local \
  -CAfile rootCA.crt -verify_return_error -verify_hostname asterisk.local
# depth=2 ... CN=BatchStack Root CA
# depth=1 ... CN=BatchStack Intermediate CA
# depth=0 CN=asterisk.local
# Verify return code: 0 (ok)
```

Reproduce the classic failure: run the server **without** `-cert_chain` and the client reports
`Verify return code: 21 (unable to verify the first certificate)`. That's the missing-intermediate problem.

## 6. What's been covered

- How roots and intermediates build trust, and why servers must send intermediates
- How the TLS 1.3 handshake differs from TLS 1.2
- Using OpenSSL to create keys, CSRs, and certificates, and to inspect and verify them
- How clients validate chains and hostnames, and how to reproduce common failures
