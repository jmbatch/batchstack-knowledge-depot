# Installing Asterisk from Source on Debian / Ubuntu

Build Asterisk with PJSIP from source, run it as a non-root user, configure a test extension, and
see where rtpengine fits.

Related: [uninstalling_asterisk_deb.md](uninstalling_asterisk_deb.md), [../tls_in_voip.md](../tls_in_voip.md)

> **Which version?** Asterisk alternates Standard and **LTS** releases. Asterisk **22** is LTS
> (supported to 2028, security fixes to 2029); check <https://docs.asterisk.org/About-the-Project/Asterisk-Versions/>
> for the current table. `chan_sip`/`sip.conf` were **removed in Asterisk 21**, so use PJSIP (`pjsip.conf`).

## 1. Download the source

```bash
cd /usr/src
sudo wget https://downloads.asterisk.org/pub/telephony/asterisk/asterisk-22-current.tar.gz
sudo tar -xzf asterisk-22-current.tar.gz
cd asterisk-22.*/
```

## 2. Install build dependencies

Asterisk ships a script that installs the right packages for your distro:

```bash
sudo contrib/scripts/install_prereq install
```

Optional: MP3 support for music on hold (also enable `format_mp3` in menuselect later):

```bash
sudo contrib/scripts/get_mp3_source.sh
```

> **Don't build pjproject separately.** Asterisk downloads and builds a known-good pjproject
> automatically (`--with-pjproject-bundled` is the default). A separately installed system pjproject
> can conflict with it.

## 3. Configure

```bash
sudo ./configure --with-jansson-bundled
```

Look for the Asterisk ASCII logo at the end: that means configure succeeded. SRTP support is detected
automatically when `libsrtp2-dev` is installed (install_prereq installs it).

## 4. Select modules (menuselect)

```bash
sudo make menuselect
```

- **Channel Drivers**: `chan_pjsip` is selected by default.
- **Resource Modules**: confirm `res_pjsip`, `res_pjsip_outbound_registration`, `res_srtp`, and (for WebRTC) `res_pjsip_transport_websocket`.
- **Add-ons**: `format_mp3` if you ran `get_mp3_source.sh`.
- Press `x` to save and exit.

Non-interactive alternative: `menuselect/menuselect --enable format_mp3 menuselect.makeopts`.

## 5. Build and install

```bash
sudo make -j"$(nproc)"
sudo make install
```

## 6. Install sample configs, the init script, and logrotate

Pick **one** config set:

```bash
sudo make samples      # every sample config, heavily commented (good for learning)
# OR
sudo make basic-pbx    # a small, working starter PBX config
```

Then:

```bash
sudo make config            # installs the service (init script / systemd unit) for your distro
sudo make install-logrotate
sudo ldconfig
```

## 7. Run Asterisk as a dedicated user

```bash
sudo groupadd --system asterisk
sudo useradd --system -g asterisk -d /var/lib/asterisk -s /usr/sbin/nologin asterisk
sudo usermod -aG audio,dialout asterisk
sudo chown -R asterisk:asterisk /etc/asterisk /var/{lib,log,spool}/asterisk /usr/lib/asterisk
sudo chmod -R u=rwX,g=rX,o= /etc/asterisk
```

Tell Asterisk which user to run as. In `/etc/asterisk/asterisk.conf`, uncomment:

```ini
[options]
runuser = asterisk
rungroup = asterisk
```

(On Debian/Ubuntu the init script also reads `AST_USER` / `AST_GROUP` from `/etc/default/asterisk`.)

## 8. Start and verify

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now asterisk
sudo systemctl status asterisk
sudo asterisk -rvvv            # attach to the running console (exit with 'exit' or Ctrl-C)
```

```text
*CLI> core show version
*CLI> pjsip show transports
```

## 9. Configure PJSIP: a softphone extension

Append to `/etc/asterisk/pjsip.conf` (skip the transport block if one already exists, e.g. from `basic-pbx`):

```ini
[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060

; ---- extension 1001 (a softphone) ----
[1001]
type=endpoint
transport=transport-udp
context=from-internal
disallow=all
allow=ulaw,alaw
auth=1001-auth
aors=1001

[1001-auth]
type=auth
auth_type=userpass
username=1001
password=ChangeMe-Str0ng!

[1001]
type=aor
max_contacts=1
remove_existing=yes
```

- **transport**: where Asterisk listens.
- **endpoint**: call settings for the device (codecs, dialplan context).
- **auth**: credentials the device registers with.
- **aor** (Address of Record): where the device can be reached; `max_contacts` lets it register.

Reload and check:

```bash
sudo asterisk -rx "pjsip reload"
sudo asterisk -rx "pjsip show endpoints"
```

## 10. Dialplan: an echo test

Add to `/etc/asterisk/extensions.conf`:

```ini
[from-internal]
exten => 600,1,Answer()
 same => n,Playback(demo-echotest)
 same => n,Echo()
 same => n,Hangup()
```

```bash
sudo asterisk -rx "dialplan reload"
```

## 11. Test with a softphone

1. In Linphone, Zoiper, or MicroSIP, add an account: user `1001`, password from `pjsip.conf`, domain = the server IP.
2. Check registration: `sudo asterisk -rx "pjsip show contacts"`.
3. Dial **600**. You should hear yourself.
4. Debug from the console:

```text
*CLI> pjsip set logger on       ; show SIP messages
*CLI> rtp set debug on          ; show RTP packets (noisy)
*CLI> rtp set debug off
```

Firewall: allow `5060/udp` (SIP) and the RTP range from `/etc/asterisk/rtp.conf` (default `10000-20000/udp`).

## 12. Where rtpengine fits

rtpengine is a **media proxy** that is controlled by a SIP proxy (Kamailio or OpenSIPS) over its own
"NG" control protocol. It isn't a SIP endpoint, and Asterisk doesn't talk to it directly. A typical
design:

```text
SIP phones / carriers ──SIP──► Kamailio (+ rtpengine module) ──SIP──► Asterisk
         └────────RTP────────► rtpengine ◄──────────RTP──────────────┘
```

Install it on Debian/Ubuntu from the distro packages (or Sipwise's repo for the newest builds):

```bash
sudo apt install -y rtpengine
```

Minimal `/etc/rtpengine/rtpengine.conf`:

```ini
[rtpengine]
interface = 203.0.113.10          ; public/media IP, or internal/IP;external/IP pairs
listen-ng = 127.0.0.1:22222       ; control socket Kamailio connects to
port-min = 30000
port-max = 40000
log-level = 6
```

```bash
sudo systemctl enable --now rtpengine-daemon   # unit name on Debian/Ubuntu packages
sudo systemctl status rtpengine-daemon
```

Then load the `rtpengine` module in Kamailio (`modparam("rtpengine", "rtpengine_sock", "udp:127.0.0.1:22222")`)
and call `rtpengine_manage()` in your routing logic.
