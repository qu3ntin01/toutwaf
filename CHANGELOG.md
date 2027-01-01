# Changelog

All notable changes of ToutWAF binary releases, newest first.

## 0.9.1 - 2027-01-01

## 0.9.0 - 2026-12-29

## 0.8.2 - 2026-12-25

## 0.8.1 - 2026-12-21

## 0.8.0 - 2026-12-13

## 0.7.15 - 2026-12-10

## 0.7.14 - 2026-12-10

## 0.7.13 - 2026-12-09

## 0.7.12 - 2026-12-09

## 0.7.11 - 2026-12-09

## 0.7.10 - 2026-12-08

## 0.7.9 - 2026-12-07

## 0.7.8 - 2026-12-06

## 0.7.7 - 2026-12-06

## 0.7.6 - 2026-11-28

## 0.7.5 - 2026-11-28

## 0.7.4 - 2026-11-23

## 0.7.3 - 2026-11-23

## 0.7.2 - 2026-11-22

## 0.7.0 - 2026-11-21

## 0.6.3 - 2026-11-20

## 0.6.2 - 2026-11-20

## 0.6.1 - 2026-11-19

## 0.6.0 - 2026-11-16

## 0.5.9 - 2026-11-16

## 0.5.8 - 2026-11-16

## 0.5.7 - 2026-11-15

- **Antivirus**: the antivirus (Horizon) is disabled in this release by one switch (not offered in the console, the API, the licence features or the extras); the installers no longer look for its programs.
- **Mirror**: installs read the ToutWAF package mirror first (signed, pinned key) with the distribution repositories as fallback (`--mirror`, `--no-mirror`).
- **Firewall**: network interfaces tab (VLAN, bridge, bond, address, MTU) with a trial and automatic rollback, persistence at boot and a protected management interface; ports can be opened on this server and on all nodes in one click; the public address has a Test button.
- **Attack resilience** (new page): reserve nodes, load shedding by DNS, layer-7 escalation, volumetric help (Cloudflare only, needs network signals from the nodes), and optional overflow forwarding between nodes (off by default, two modes, signed forwarding); presets, a general kill switch and "undo everything"; an advantages/drawbacks table lets the user choose each solution.
- **Node zones and relays**: a zone per node, the nodes x servers matrix, per-site inter-zone fallback, nodes with no reachable origin leave the DNS answer; the console reaches a server only a node can see through a bounded, audited relay (two switches, off by default).
- **Backup and restore**: manual backup, restore points and a fresh-server restore (`install.sh --restore`), available only when ToutWAF Backup is activated.
- **Mail gateway**: optional automatic updates with a stored, sealed SSH access (toggle, window, back-off, forget).
- **Console**: free public certificate for the console with the same key (pins stay valid), renewal, back to self-signed; node updates from the console with live progress and failure reasons; new Architecture page (simple and advanced views of the installation and of how traffic flows); jobs interrupted by a restart get an `interrupted` state; the address picker layout and hints are fixed.
- **Installers**: `LC_ALL=C` for `stat` (French-locale refusal of the upgrade helper), `--private-host`, `--restore`.
- **API**: `GET /architecture`; the module list accepts `toutwaf-backup`.

## 0.5.6 - 2026-11-14

- **Mail gateway** (Courrier): the generated Rspamd Lua file no longer starts with a `#` comment (Rspamd refused the whole configuration); Postfix is restarted when a reload left it listening on the loopback only, the SMTP port is checked on a reachable address, opened in firewalld/ufw by the application, and the optional `btree` TLS caches (absent on EL 10) are gone; a backup is put back as files only and the default SELinux types are restored (a copy of the backup folders had turned `/etc` and `/etc/postfix` into `var_lib_t`); the official Rspamd repository is added when EPEL does not carry Rspamd (EL 10); the DNS record proposed for the gateway name always uses a public address; the end-to-end test says why the real mail server refused the message (domain not hosted, mailbox unknown); the protected domains that a linked ToutPanel mail server does not host are listed and can be declared on it in one click.
- **ToutWAF Backup deployment**: the address of ToutWAF given to the backup server is one address everywhere (the setting, then the host entered in the access settings, then the configuration file), with the secret path; the pairing probe is a POST; the deployment follows in the task window with a live journal and a "still running" line; the token and the setup link are made as the service user; a distinct cause when the server answers but its first-run setup is not finished; the job form is prefilled and proposes the datastore of the server.
- **Nodes and web servers**: an address that points to the console port is refused for a node (nodes join on their own port); the network plan of a web server served by nodes does not probe the origin flows from the console and opens them for the nodes too; the address check explains NAT loopback instead of blaming a firewall; the sites list shows the certificate that ToutWAF itself holds when it terminates TLS; the host/WAF link page shows an error and a retry instead of loading forever.
- **Installers**: the system update uses `--skip-broken` (dnf, yum); the OpenSSL Ed25519 probe uses a one-byte message (OpenSSL 3 refuses an empty one).

## 0.5.5 - 2026-11-11

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.4 - 2026-11-10

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.3 - 2026-11-09

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.2 - 2026-11-08

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.1 - 2026-11-08

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.0 - 2026-11-07

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.4 - 2026-11-07

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.3 - 2026-11-03

- Staging build for internal verification. It is not a release and has not been published.

## 0.3.1 - 2026-10-18

- Staging build for internal verification. It is not a release and has not been published.

## 0.2.0-dev.7 (promoted from dev) - 2026-10-05

## 0.2.0-dev.7

- **Signed releases**: `SHA256SUMS` is now signed (Ed25519) and the installers verify the signature with a built-in public key before installing or updating. A bad signature always aborts; a missing signature aborts for 0.2.0-dev.7 and later. Releases before dev.7 are unsigned. On systems whose OpenSSL cannot verify Ed25519 (RHEL-family 8) the installer uses a built-in Python verifier.
- Same binaries and features as 0.2.0-dev.6 (Linux and Windows, Intel/AMD and ARM64; Docker image; ToutPanel web servers; installer compatibility check).

## 0.2.0-dev.6 (promoted from dev) - 2026-10-05

## 0.2.0-dev.6

- **Linux compatibility**: the installer checks the system before changing anything (`--check-compat`, `--skip-os-check`) and lists compatible versions. Full install test passed on 30 container images: AlmaLinux/Rocky/Oracle 8-10, CentOS Stream 9-10, Fedora 41-44, Amazon Linux 2023, Debian 11-13, Ubuntu 20.04-26.04, openSUSE Leap 15.6/16.0, Tumbleweed, Arch; RHEL 8-10 validated on Red Hat UBI images. New families: SUSE, Arch, Amazon.
- **ARM64** (Raspberry Pi 64-bit, Graviton, Ampere) and **Windows ARM64**: binaries included. Emulation-tested only (Linux), never run on real ARM hardware; 32-bit ARM is refused.
- **Docker image** (amd64/arm64) with compose files for Mac (Apple Silicon and Intel) and any Docker host; native macOS is not provided.
- **ToutPanel integration**: Cluster > Web servers (install through command or SSH, dedicated token, TLS pin endpoint, heartbeat and status).
- Free edition documented: 5 sites, 1 node, 2 users, 1 organisation, 50 million requests per month.

## 0.2.0-dev.5 (promoted from dev) - 2026-10-03

Pre-release of ToutWAF 0.2.0 (dev channel).

- Product updates from the console: pick the channel (stable or dev), a banner and notification as soon as a new version is published (checked every 5 minutes), release notes, "Update now" with live progress and automatic rollback.
- Host firewall: the installer opens the ports ToutWAF needs automatically (firewalld / ufw), with a Settings > Firewall card to open them later; the agent port 9444 is never opened publicly.
- New default installation directory: /var/toutwaf (bin, conf, data, logs; option --home). Existing installations keep their paths.
- Free edition: 5 sites, 1 node, 2 users.
- Much better detection of the technology behind your site in the first-run wizard (WordPress, Joomla, Drupal, Magento, PrestaShop, Laravel, Django, Next.js, Nextcloud and many more) with confidence and evidence; the wizard can be skipped; help next to the origin URL field.
- The certificate order button now shows its errors; stale console tokens are renewed automatically.
- Menu sections start folded; Definitions table fits smaller screens.
- Known limits: HTTP/3, PostgreSQL and ARM64 packages are not included yet; the Windows installer script is not yet validated end to end on a real Windows host (the Windows agent is).

## 0.2.0-dev.4 (promoted from dev) - 2026-10-03

Pre-release of ToutWAF 0.2.0 (dev channel).

- New default look: Aurora (light, blue accent) with the Plus Jakarta Sans font; six other themes, light/dark/system mode and your own accent colour.
- Cluster: add existing Linux and Windows servers from the console, with live resources, a security score, an audit with one-click remote fixes (preview and undo), mini-EDR alerts, ClamAV / Microsoft Defender scans, a remote terminal and an install over SSH (including the ToutPanel web server).
- Automatic definitions: 19 sources updated every hour (OWASP CRS, Emerging Threats Open signatures converted to virtual patches, IP reputation lists, Tor exits, GeoIP, bad user agents, CISA KEV advisories), with integrity checks, automatic rollback and a master switch in the console.
- Much stronger detection engine: decoding of hidden payloads (base64, hex, UTF-7, double encoding), new NoSQL, LDAP, mail-header, SSI, SSTI, command and path-traversal detectors. Measured with GoTestWAF: 673/673 attacks blocked, 0/141 false positives; 89.9 % raw on a public payload set never seen during development (99.95 % without non-attack fuzz fragments).
- Setup assistant: checks ports 80/443 from outside, certificates and the data plane.
- The installer speaks 10 languages: it follows your system language, or use --fr, --de, --es, --it, --pt, --nl, --ru, --zh, --ar, --en.
- Known limits: HTTP/3, PostgreSQL and ARM64 packages are not included yet; the Windows installer script is not yet validated end to end on a real Windows host (the Windows agent is).

## 0.2.0-dev.1 (promoted from dev) - 2026-10-02

First public release of ToutWAF, a self-hosted web application and API protection platform.

- Web application firewall with detection for SQL injection, XSS, command injection, file inclusion, SSRF, XXE, template injection and more, with a detection mode before blocking.
- API protection: OpenAPI and GraphQL validation, JWT checks, rate limiting per consumer, response data-leak prevention.
- Bot management, anti-DDoS rate limiting, IP and country rules, IP reputation lists and automatic bans.
- Web console in 10 languages with 7 themes, accent colours, live events, false-positive handling and policy versions with rollback.
- Secure console access: secret panel link, one-time setup link, changeable account and password.
- Backups with off-site copies (S3-compatible storage, SFTP, WebDAV), encryption, retention and restore tests.
- Reverse proxy with TLS, HTTP/2, load balancing and health checks; ACME certificates.
- Installer for Linux (AlmaLinux, Rocky, Debian, Ubuntu) and Windows with install, update and uninstall.
- Known limits: HTTP/3, PostgreSQL and ARM64 packages are not included yet; the Windows installer has not been validated on a real Windows host.
