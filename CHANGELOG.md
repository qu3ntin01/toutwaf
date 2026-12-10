# Changelog

All notable changes of ToutWAF binary releases, newest first.

## 0.7.15-dev (build dd20ac708b7a) - 2026-12-10

## 0.7.14-dev (build 01d5446fb173) - 2026-12-10

## 0.7.13-dev (build 4d09fde9a558) - 2026-12-09

## 0.7.12-dev (build b4cc6ab07666) - 2026-12-09

## 0.7.11-dev (build 139356cc205a) - 2026-12-09

## 0.7.10-dev (build c3578883c813) - 2026-12-08

## 0.7.9-dev (build 0e4dd38ff799) - 2026-12-07

## 0.7.8-dev (build 7c4ec5758220) - 2026-12-07

## 0.7.7-dev (build 65fb8ba86b85) - 2026-12-06

## 0.7.6-dev (build 8e448dc75aa9) - 2026-11-28

## 0.7.4-dev (build 9e6ed980cb75) - 2026-11-23

## 0.5.5-dev (build 32e19349060b) - 2026-11-11

- Staging build for internal verification. It is not a release and has not been published.

## 0.5.4-dev (build a9c3290889a7) - 2026-11-10

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.3-dev (build 39d2888b2398) - 2026-11-02

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.2-dev (build 191688cdd497) - 2026-10-31

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.1-dev (build 7bcca2d6838e) - 2026-10-27

- Staging build for internal verification. It is not a release and has not been published.

## 0.4.0-dev (build 8cbf886c7076) - 2026-10-26

- Staging build for internal verification. It is not a release and has not been published.

## 0.3.3-dev (build f7cbf0205867) - 2026-10-18

- Staging build for internal verification. It is not a release and has not been published.

## 0.3.2-dev (build f876c108062b) - 2026-10-18

- Staging build for internal verification. It is not a release and has not been published.

## 0.3.1-dev (build df5926fd12ee) - 2026-10-18

- Staging build for internal verification. It is not a release and has not been published.

## 0.3.0-dev (build 765fc9bbd8d8) - 2026-10-18

- Staging build for internal verification. It is not a release and has not been published.

## 0.2.0-dev.9 - 2026-10-06

## 0.2.0-dev.9

- **Live attack map** (Map page and a widget on the home dashboard): 3D globe or flat 2D map, live feed or any period, animated attack arcs, top origins and attack types, full-screen and TV mode. Origins are placed at country level.
- **Fuller home dashboard**: threat level, platform health, latest incidents, top ASNs and user agents.
- **Analytics** (new section): visitors online, sessions, pages, sources and campaigns, countries, browsers and devices, behaviour, performance, security traffic, events and goals, comparison with the previous period, CSV export. Cookieless; a first-party tracker injected by ToutWAF measures screen size, scroll depth, engaged time, Core Web Vitals and custom events, switchable per site, with an allowed-origins list and a manual snippet mode.
- **Customisable pages**: block, rate-limit, browser check, captcha, access denied, maintenance and error pages with a gallery of designs, a no-code editor, an advanced HTML editor, live preview, versions and per-site overrides. Configurable captcha: proof of work, built-in image captcha, Turnstile, hCaptcha, reCAPTCHA.
- **Network check** in the Add server and Web servers wizards: required ports in both directions, live verification, ready-to-copy firewall rules, one-click fixes where possible.
- **ToutPanel**: "Also create this site in ToutPanel" in Add site (panel API token), "This machine" proposed first in the Web servers wizard, ToutWAF is the only WAF offered.
- **Agent and data plane verify the control plane by its certificate fingerprint** instead of the host name, so enrolment works by IP address or NAT address; new `toutwaf-cp tls regenerate` keeps the key.
- Sidebar shows only the section of the current page; the version badge shows the running version; the top bar shows the distribution with a logo; translations reviewed (not by native speakers).
- **ToutPanel 0.5.1 integration**: installing ToutPanel from ToutWAF with every installer option (loaded from the published options file), strict link mode, automatic certificate pinning from the panel heartbeat, official uninstall, honours rate-limit delays, clear message when the panel refuses the WAF address, "Behind ToutWAF" check, deep link to a site's SSL tab, notice when the panel drops the access token.
- **Web server section** (when linked to ToutPanel): sites, FTP, PHP, backups, DNS zones through the panel API; certificates held by ToutWAF and drivable from ToutPanel; ToutPanel integration on/off switch in Cluster.
- Fixes: site creation in ToutPanel (required domains field), a second server created when the agent was reinstalled, long single-line SSH output truncated, AI assistant drawer unreadable on glass themes.

## 0.2.0-dev.8 - 2026-10-05

## 0.2.0-dev.8

- **ToutPanel installed from ToutWAF always uses ToutWAF**: the other WAF engines (BunkerWeb, SafeLine) are no longer offered in the Add server wizard.
- **Web servers wizard**: "This machine" (same server as ToutWAF) is proposed first, "Another server" is the alternative.
- **Fix: agent installation over SSH failed with "Could not resolve host"** when the console was opened through a name only the administrator's computer could resolve. New field "ToutWAF address as seen from the server", a pre-flight check before anything is installed (name resolution and TLS connection, with clear instructions), a safer default address, and new console certificates that also list the machine's IP addresses (existing certificates are not regenerated).
- **Fix: the version badge in the menu** showed a fixed 1.0.2; it now shows the version that is really running.
- **Top bar**: shows the running distribution, its version and a logo (for example AlmaLinux 10, amd64) instead of just the system and architecture. Logos are simplified marks.
- Same binaries otherwise as 0.2.0-dev.7 (signed release, Linux and Windows on Intel/AMD and ARM64).

## 0.2.0-dev.7 - 2026-10-05

## 0.2.0-dev.7

- **Signed releases**: `SHA256SUMS` is now signed (Ed25519) and the installers verify the signature with a built-in public key before installing or updating. A bad signature always aborts; a missing signature aborts for 0.2.0-dev.7 and later. Releases before dev.7 are unsigned. On systems whose OpenSSL cannot verify Ed25519 (RHEL-family 8) the installer uses a built-in Python verifier.
- Same binaries and features as 0.2.0-dev.6 (Linux and Windows, Intel/AMD and ARM64; Docker image; ToutPanel web servers; installer compatibility check).

## 0.2.0-dev.6 - 2026-10-04

## 0.2.0-dev.6

- **Linux compatibility**: the installer checks the system before changing anything (`--check-compat`, `--skip-os-check`) and lists compatible versions. Full install test passed on 30 container images: AlmaLinux/Rocky/Oracle 8-10, CentOS Stream 9-10, Fedora 41-44, Amazon Linux 2023, Debian 11-13, Ubuntu 20.04-26.04, openSUSE Leap 15.6/16.0, Tumbleweed, Arch; RHEL 8-10 validated on Red Hat UBI images. New families: SUSE, Arch, Amazon.
- **ARM64** (Raspberry Pi 64-bit, Graviton, Ampere) and **Windows ARM64**: binaries included. Emulation-tested only (Linux), never run on real ARM hardware; 32-bit ARM is refused.
- **Docker image** (amd64/arm64) with compose files for Mac (Apple Silicon and Intel) and any Docker host; native macOS is not provided.
- **ToutPanel integration**: Cluster > Web servers (install through command or SSH, dedicated token, TLS pin endpoint, heartbeat and status).
- Free edition documented: 5 sites, 1 node, 2 users, 1 organisation, 50 million requests per month.

## 0.2.0-dev.5 - 2026-10-03

Pre-release of ToutWAF 0.2.0 (dev channel).

- Product updates from the console: pick the channel (stable or dev), a banner and notification as soon as a new version is published (checked every 5 minutes), release notes, "Update now" with live progress and automatic rollback.
- Host firewall: the installer opens the ports ToutWAF needs automatically (firewalld / ufw), with a Settings > Firewall card to open them later; the agent port 9444 is never opened publicly.
- New default installation directory: /var/toutwaf (bin, conf, data, logs; option --home). Existing installations keep their paths.
- Free edition: 5 sites, 1 node, 2 users.
- Much better detection of the technology behind your site in the first-run wizard (WordPress, Joomla, Drupal, Magento, PrestaShop, Laravel, Django, Next.js, Nextcloud and many more) with confidence and evidence; the wizard can be skipped; help next to the origin URL field.
- The certificate order button now shows its errors; stale console tokens are renewed automatically.
- Menu sections start folded; Definitions table fits smaller screens.
- Known limits: HTTP/3, PostgreSQL and ARM64 packages are not included yet; the Windows installer script is not yet validated end to end on a real Windows host (the Windows agent is).

## 0.2.0-dev.4 - 2026-10-03

Pre-release of ToutWAF 0.2.0 (dev channel).

- New default look: Aurora (light, blue accent) with the Plus Jakarta Sans font; six other themes, light/dark/system mode and your own accent colour.
- Cluster: add existing Linux and Windows servers from the console, with live resources, a security score, an audit with one-click remote fixes (preview and undo), mini-EDR alerts, ClamAV / Microsoft Defender scans, a remote terminal and an install over SSH (including the ToutPanel web server).
- Automatic definitions: 19 sources updated every hour (OWASP CRS, Emerging Threats Open signatures converted to virtual patches, IP reputation lists, Tor exits, GeoIP, bad user agents, CISA KEV advisories), with integrity checks, automatic rollback and a master switch in the console.
- Much stronger detection engine: decoding of hidden payloads (base64, hex, UTF-7, double encoding), new NoSQL, LDAP, mail-header, SSI, SSTI, command and path-traversal detectors. Measured with GoTestWAF: 673/673 attacks blocked, 0/141 false positives; 89.9 % raw on a public payload set never seen during development (99.95 % without non-attack fuzz fragments).
- Setup assistant: checks ports 80/443 from outside, certificates and the data plane.
- The installer speaks 10 languages: it follows your system language, or use --fr, --de, --es, --it, --pt, --nl, --ru, --zh, --ar, --en.
- Known limits: HTTP/3, PostgreSQL and ARM64 packages are not included yet; the Windows installer script is not yet validated end to end on a real Windows host (the Windows agent is).

## 0.2.0-dev.3 - 2026-10-03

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

## 0.2.0-dev.2 - 2026-10-02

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

## 0.2.0-dev.1 - 2026-10-02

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
