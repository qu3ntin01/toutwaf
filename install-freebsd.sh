#!/bin/sh
# ToutWAF installer for FreeBSD 14 and 15 (amd64; no archive is published for arm64: its data plane is not built).
#
#   fetch -o - https://repo.qu3ntin.com/toutwaf/toutwaf/-/raw/main/install-freebsd.sh | sh        (or: sh install-freebsd.sh [options])
#
# What it does, in this order (each step is repeated safely: running it again is an update of what changed):
#   1. packages: the ToutWAF package repository first (signed with its own key, whose fingerprint is embedded below and never fetched from the
#      same place), the FreeBSD upstream repository as fallback, short timeouts. The list follows the --features you ask for.
#   2. the user `toutwaf`, the home /var/toutwaf (bin conf data logs), the state directories of the root helpers.
#   3. the release: channel.json, the archive toutwaf-freebsd-<arch>.tar.gz, SHA256SUMS and its Ed25519 signature (checked against the embedded
#      public key, refused when missing or wrong), the SHA-256 of the archive; the programs are installed atomically, the previous ones kept as *.prev.
#   4. the root helpers (toutwaf-fw, -vpn, -jobs, -time, -upgrade) and toutwaf_helpers, the one root daemon that replaces the systemd path units;
#      the rc.d scripts; log rotation (newsyslog); mac_portacl(4) so that the unprivileged data plane can listen on 80 and 443.
#   5. pf: the anchors of ToutWAF in /etc/pf.conf (translation anchors before the filter rules, filter anchors last), checked with pfctl -n first.
#   6. configuration (never overwritten: new defaults go to *.dist), the console account (toutwaf-cp bootstrap), the link of the local data plane.
#   7. services enabled in rc.conf and started; the console address, the one-time setup link and the administrator password are printed once.
# --update downloads the latest release the same way, keeps the configuration, restarts the services, checks their health and puts the previous
# programs back when it fails. --uninstall removes the programs, the services and the pf anchors (configuration and data stay unless --purge).
# The antivirus is not offered on FreeBSD.
#
# Options:  --dry-run  --yes  --features LIST  --no-mirror  --repo-url URL  --packages-only  --no-packages  --no-start  --no-portacl  --no-pf
#           --update  --uninstall [--purge]  --channel stable|dev  --version X.Y.Z[.W]  --tarball FILE  --base-url URL  --lang CODE  --home DIR
#           --component all|cp|dp  --cp-url URL --enroll-token T --cp-ca FILE   (a data plane that joins an existing control plane)
#           --no-agent   a data plane that joins a control plane also gets the ToutWAF agent of its machine, enrolled by itself (it serves the DNS
#                        role when the console gives it to the node; no port, no role by itself); --no-agent refuses it (also TOUTWAF_NO_AGENT=1;
#                        remembered in <conf>/no-agent for the updates), --agent takes the refusal back
#           --public-host H  --cp-port N  --http-port N  --https-port N  --emit-rc DIR  --emit-helpers DIR
# Environment (tests): TOUTWAF_FBSD_ROOT (prefix of every written path), TOUTWAF_FBSD_TIMEOUT, TOUTWAF_RELEASE_PUBKEY (raw key, base64, or a file),
#           TOUTWAF_FBSD_REPO (package repository base), TOUTWAF_SRC_PRIMARY (release source)
set -eu

DEFAULT_REPO_BASE="https://repo.qu3ntin.com/include/toutwaf/freebsd/-/raw/main"
REPO_FPR="a29c0e3537d31128da50a6d04e86e6460ead7eec0a0115624004c2a13485cb92"
RELEASE_PUBKEY_DEFAULT='gPNG5qkoXV0gO8qTrENwPvxBxHJDbZ6G36UMvAcCJm0='
RELEASE_PUBKEY_ID='3fc61b30f128ff14'
SRC_PRIMARY="${TOUTWAF_SRC_PRIMARY:-https://repo.qu3ntin.com/toutwaf/toutwaf/-/raw}"
SRC_FALLBACK="https://raw.githubusercontent.com/qu3ntin01/toutwaf"
DEFAULT_CHANNEL="stable"
TIMEOUT="${TOUTWAF_FBSD_TIMEOUT:-10}"
ROOT="${TOUTWAF_FBSD_ROOT:-}"
NO_AGENT=0; case "${TOUTWAF_NO_AGENT:-}" in 1|yes|true|on) NO_AGENT=1;; esac; WITH_AGENT=0
FEAT_GIVEN=0; DRY=0; YES=0; MIRROR=1; PKGONLY=0; NOPKG=0; NOSTART=0; NOPORTACL=0; NOPF=0; ACTION=install; PURGE=0
FEATURES="core,firewall,vpn,backup"; REPO_BASE="${TOUTWAF_FBSD_REPO:-$DEFAULT_REPO_BASE}"; EMIT=""; EMIT_HELPERS=""
CHANNEL=""; WANT_VERSION=""; TARBALL=""; BASE_URL=""; LANG_CODE=""; HOME_DIR="/var/toutwaf"; COMPONENT=all
CP_URL=""; ENROLL_TOKEN=""; CP_CA=""; PUBLIC_HOST=""; CP_PORT=9443; HTTP_PORT=80; HTTPS_PORT=443

# ---- messages ---------------------------------------------------------------------------------------------------------------
read_catalog() { cat <<'TW_CATALOG'
en|m_title|ToutWAF installer for FreeBSD
en|m_not_freebsd|This installer is for FreeBSD (uname says %s)
en|m_root|Run as root (or use --dry-run)
en|m_system|System: FreeBSD ABI %s, features: %s
en|m_dry|Dry run: nothing is changed
en|m_abi_unmirrored|ABI %s is not mirrored (14 and 15, amd64 and aarch64): FreeBSD upstream only
en|m_mirror_off|ToutWAF package repository disabled: FreeBSD upstream only
en|m_mirror_down|The ToutWAF package repository does not answer (%s): the FreeBSD upstream repository is used instead
en|m_mirror_ok|Package source: ToutWAF repository (signed, key fingerprint embedded), FreeBSD upstream as fallback
en|m_pkgs|Packages: %s
en|m_pkg_fail|pkg install failed (see above): run again with --no-mirror to use FreeBSD upstream only
en|m_pkg_bootstrap|Installing the pkg tool (bootstrap from the FreeBSD repository)
en|m_pkg_bootstrap_fail|The pkg tool is missing and could not be bootstrapped (see above): install it with pkg bootstrap, then run this installer again
en|m_user_dirs|User and directories ready (%s)
en|m_fetch|Downloading ToutWAF %s (%s)
en|m_no_release|Cannot reach the release channel (%s)
en|m_no_asset|ToutWAF %s has no FreeBSD build for %s: see docs/design/freebsd.md
en|m_sha_ok|SHA-256 verified
en|m_sha_bad|SHA-256 of the archive does not match: installation refused
en|m_sig_ok|Release signature verified (key %s)
en|m_sig_bad|Release signature verification FAILED: installation refused
en|m_sig_missing|The release has no signature (SHA256SUMS.sig): installation refused
en|m_sig_tool|Cannot verify the release signature: openssl with Ed25519 support is required (fail closed)
en|m_installed|Installed %s
en|m_uptodate|%s is already up to date
en|m_helpers|Root helpers, rc.d scripts and log rotation installed
en|m_pf|pf: the anchors of ToutWAF were added to %s (previous file kept as %s)
en|m_pf_same|pf: the anchors of ToutWAF are already in %s
en|m_pf_bad|pf rejected the new %s (%s): the previous file was put back and pf was not touched
en|m_cfg|Configuration written in %s
en|m_cfg_keep|Keeping the existing %s (new defaults in %s)
en|m_started|Services enabled and started: %s
en|m_nostart|Services installed but not started (--no-start): service toutwaf_cp start
en|m_panel|Console: %s
en|m_setup_link|One-time setup link: %s
en|m_admin|Administrator: %s, password: %s (shown once, keep it)
en|m_bootstrap_fail|The console account could not be created: run toutwaf-cp bootstrap, see %s
en|m_link_fail|The data plane was not linked to the console: see %s
en|m_update_ok|Updated: %s
en|m_update_none|Already at the latest version (%s)
en|m_rollback|The update failed (%s): the previous version was put back
en|m_not_installed|ToutWAF is not installed here (%s is missing): run the installer without --update
en|m_removed|ToutWAF removed; configuration and data are kept in %s (--purge removes them)
en|m_left_tunnels|WireGuard tunnels were left in place (they are configuration of this machine): %s. To remove one: wg-quick down NAME; sysrc wireguard_interfaces-=NAME; rm /usr/local/etc/wireguard/NAME.conf
en|m_arm64|FreeBSD on ARM64: no release is published for this architecture in this version (every archive holds the data plane, and the data plane is not built for FreeBSD ARM64). Use FreeBSD amd64, or --tarball with a build of your own
en|m_removed_purge|ToutWAF removed with its configuration, data and logs
en|m_unknown_opt|Unknown option: %s
en|m_bad_feature|Unknown feature: %s
en|m_bad_value|Invalid value for %s: %s
en|m_av_off|The antivirus is not installed: it is not offered on FreeBSD
en|m_done|Done
fr|m_title|Installateur ToutWAF pour FreeBSD
fr|m_not_freebsd|Cet installateur est pour FreeBSD (uname indique %s)
fr|m_root|Exécutez en root (ou utilisez --dry-run)
fr|m_system|Système : FreeBSD ABI %s, fonctions : %s
fr|m_dry|Essai à blanc : rien n'est modifié
fr|m_abi_unmirrored|L'ABI %s n'est pas en miroir (14 et 15, amd64 et aarch64) : dépôt FreeBSD amont seulement
fr|m_mirror_off|Dépôt de paquets ToutWAF désactivé : dépôt FreeBSD amont seulement
fr|m_mirror_down|Le dépôt de paquets ToutWAF ne répond pas (%s) : le dépôt FreeBSD amont est utilisé à la place
fr|m_mirror_ok|Source des paquets : dépôt ToutWAF (signé, empreinte de clé intégrée), dépôt FreeBSD amont en repli
fr|m_pkgs|Paquets : %s
fr|m_pkg_fail|pkg install a échoué (voir plus haut) : relancez avec --no-mirror pour n'utiliser que le dépôt FreeBSD amont
fr|m_pkg_bootstrap|Installation de l'outil pkg (amorçage depuis le dépôt FreeBSD)
fr|m_pkg_bootstrap_fail|L'outil pkg est absent et n'a pas pu être amorcé (voir plus haut) : installez-le avec pkg bootstrap, puis relancez cet installateur
fr|m_user_dirs|Utilisateur et répertoires prêts (%s)
fr|m_fetch|Téléchargement de ToutWAF %s (%s)
fr|m_no_release|Le canal de publication est inaccessible (%s)
fr|m_no_asset|ToutWAF %s n'a pas de build FreeBSD pour %s : voir docs/design/freebsd.md
fr|m_sha_ok|SHA-256 vérifié
fr|m_sha_bad|Le SHA-256 de l'archive ne correspond pas : installation refusée
fr|m_sig_ok|Signature de la version vérifiée (clé %s)
fr|m_sig_bad|La vérification de la signature de la version a ÉCHOUÉ : installation refusée
fr|m_sig_missing|La version n'a pas de signature (SHA256SUMS.sig) : installation refusée
fr|m_sig_tool|Impossible de vérifier la signature : openssl avec Ed25519 est nécessaire (refus par défaut)
fr|m_installed|%s installé
fr|m_uptodate|%s est déjà à jour
fr|m_helpers|Assistants root, scripts rc.d et rotation des journaux installés
fr|m_pf|pf : les ancres de ToutWAF ont été ajoutées à %s (ancien fichier conservé sous %s)
fr|m_pf_same|pf : les ancres de ToutWAF sont déjà dans %s
fr|m_pf_bad|pf a refusé le nouveau %s (%s) : l'ancien fichier a été remis et pf n'a pas été modifié
fr|m_cfg|Configuration écrite dans %s
fr|m_cfg_keep|%s existant conservé (nouvelles valeurs par défaut dans %s)
fr|m_started|Services activés et démarrés : %s
fr|m_nostart|Services installés mais non démarrés (--no-start) : service toutwaf_cp start
fr|m_panel|Console : %s
fr|m_setup_link|Lien d'installation à usage unique : %s
fr|m_admin|Administrateur : %s, mot de passe : %s (affiché une seule fois, conservez-le)
fr|m_bootstrap_fail|Le compte de la console n'a pas pu être créé : lancez toutwaf-cp bootstrap, voir %s
fr|m_link_fail|Le plan de données n'a pas été relié à la console : voir %s
fr|m_update_ok|Mis à jour : %s
fr|m_update_none|Déjà à la dernière version (%s)
fr|m_rollback|La mise à jour a échoué (%s) : la version précédente a été remise
fr|m_not_installed|ToutWAF n'est pas installé ici (%s manque) : lancez l'installateur sans --update
fr|m_removed|ToutWAF supprimé ; configuration et données conservées dans %s (--purge les supprime)
fr|m_left_tunnels|Tunnels WireGuard laissés en place (ils font partie de la configuration de cette machine) : %s. Pour en retirer un : wg-quick down NOM ; sysrc wireguard_interfaces-=NOM ; rm /usr/local/etc/wireguard/NOM.conf
fr|m_arm64|FreeBSD sur ARM64 : aucune version n'est publiée pour cette architecture dans cette version (chaque archive contient le plan de données, qui n'est pas construit pour FreeBSD ARM64). Utilisez FreeBSD amd64, ou --tarball avec votre propre compilation
fr|m_removed_purge|ToutWAF supprimé avec sa configuration, ses données et ses journaux
fr|m_unknown_opt|Option inconnue : %s
fr|m_bad_feature|Fonction inconnue : %s
fr|m_bad_value|Valeur invalide pour %s : %s
fr|m_av_off|L'antivirus n'est pas installé : il n'est pas proposé sous FreeBSD
fr|m_done|Terminé
es|m_title|Instalador de ToutWAF para FreeBSD
es|m_not_freebsd|Este instalador es para FreeBSD (uname dice %s)
es|m_root|Ejecute como root (o use --dry-run)
es|m_system|Sistema: FreeBSD ABI %s, funciones: %s
es|m_dry|Simulación: no se cambia nada
es|m_abi_unmirrored|La ABI %s no está en el espejo (14 y 15, amd64 y aarch64): solo el repositorio de FreeBSD
es|m_mirror_off|Repositorio de paquetes de ToutWAF desactivado: solo el de FreeBSD
es|m_mirror_down|El repositorio de paquetes de ToutWAF no responde (%s): se usa el de FreeBSD
es|m_mirror_ok|Origen de paquetes: repositorio de ToutWAF (firmado, huella de clave integrada) y el de FreeBSD como respaldo
es|m_pkgs|Paquetes: %s
es|m_pkg_fail|pkg install falló (vea arriba): vuelva a ejecutar con --no-mirror para usar solo FreeBSD
es|m_pkg_bootstrap|Instalando la herramienta pkg (arranque desde el repositorio de FreeBSD)
es|m_pkg_bootstrap_fail|Falta la herramienta pkg y no se pudo arrancar (vea arriba): instálela con pkg bootstrap y vuelva a ejecutar este instalador
es|m_user_dirs|Usuario y directorios listos (%s)
es|m_fetch|Descargando ToutWAF %s (%s)
es|m_no_release|No se puede acceder al canal de versiones (%s)
es|m_no_asset|ToutWAF %s no tiene compilación de FreeBSD para %s: vea docs/design/freebsd.md
es|m_sha_ok|SHA-256 verificado
es|m_sha_bad|El SHA-256 del archivo no coincide: instalación rechazada
es|m_sig_ok|Firma de la versión verificada (clave %s)
es|m_sig_bad|La verificación de la firma de la versión FALLÓ: instalación rechazada
es|m_sig_missing|La versión no tiene firma (SHA256SUMS.sig): instalación rechazada
es|m_sig_tool|No se puede verificar la firma: se necesita openssl con Ed25519 (se rechaza por defecto)
es|m_installed|%s instalado
es|m_uptodate|%s ya está actualizado
es|m_helpers|Ayudantes root, scripts rc.d y rotación de registros instalados
es|m_pf|pf: se añadieron las anclas de ToutWAF a %s (archivo anterior guardado como %s)
es|m_pf_same|pf: las anclas de ToutWAF ya están en %s
es|m_pf_bad|pf rechazó el nuevo %s (%s): se restauró el archivo anterior y pf no se tocó
es|m_cfg|Configuración escrita en %s
es|m_cfg_keep|Se conserva el %s existente (nuevos valores por defecto en %s)
es|m_started|Servicios activados e iniciados: %s
es|m_nostart|Servicios instalados pero no iniciados (--no-start): service toutwaf_cp start
es|m_panel|Consola: %s
es|m_setup_link|Enlace de configuración de un solo uso: %s
es|m_admin|Administrador: %s, contraseña: %s (se muestra una vez, guárdela)
es|m_bootstrap_fail|No se pudo crear la cuenta de la consola: ejecute toutwaf-cp bootstrap, vea %s
es|m_link_fail|El plano de datos no se enlazó con la consola: vea %s
es|m_update_ok|Actualizado: %s
es|m_update_none|Ya está en la última versión (%s)
es|m_rollback|La actualización falló (%s): se restauró la versión anterior
es|m_not_installed|ToutWAF no está instalado aquí (falta %s): ejecute el instalador sin --update
es|m_removed|ToutWAF eliminado; configuración y datos se conservan en %s (--purge los elimina)
es|m_left_tunnels|Túneles WireGuard dejados en su sitio (son configuración de esta máquina): %s. Para quitar uno: wg-quick down NOMBRE; sysrc wireguard_interfaces-=NOMBRE; rm /usr/local/etc/wireguard/NOMBRE.conf
es|m_arm64|FreeBSD en ARM64: no se publica ninguna versión para esta arquitectura en esta versión (cada archivo contiene el plano de datos, que no se compila para FreeBSD ARM64). Use FreeBSD amd64, o --tarball con una compilación propia
es|m_removed_purge|ToutWAF eliminado con su configuración, datos y registros
es|m_unknown_opt|Opción desconocida: %s
es|m_bad_feature|Función desconocida: %s
es|m_bad_value|Valor no válido para %s: %s
es|m_av_off|El antivirus no se instala: no se ofrece en FreeBSD
es|m_done|Hecho
de|m_title|ToutWAF-Installer für FreeBSD
de|m_not_freebsd|Dieser Installer ist für FreeBSD (uname meldet %s)
de|m_root|Als root ausführen (oder --dry-run verwenden)
de|m_system|System: FreeBSD-ABI %s, Funktionen: %s
de|m_dry|Testlauf: nichts wird geändert
de|m_abi_unmirrored|Die ABI %s wird nicht gespiegelt (14 und 15, amd64 und aarch64): nur das FreeBSD-Upstream-Repository
de|m_mirror_off|ToutWAF-Paketquelle deaktiviert: nur FreeBSD-Upstream
de|m_mirror_down|Die ToutWAF-Paketquelle antwortet nicht (%s): stattdessen wird das FreeBSD-Upstream-Repository verwendet
de|m_mirror_ok|Paketquelle: ToutWAF-Repository (signiert, Schlüssel-Fingerabdruck eingebettet), FreeBSD-Upstream als Rückfall
de|m_pkgs|Pakete: %s
de|m_pkg_fail|pkg install ist fehlgeschlagen (siehe oben): mit --no-mirror erneut starten, um nur FreeBSD-Upstream zu verwenden
de|m_pkg_bootstrap|pkg wird installiert (Bootstrap aus dem FreeBSD-Repository)
de|m_pkg_bootstrap_fail|pkg fehlt und konnte nicht installiert werden (siehe oben): mit pkg bootstrap installieren und diesen Installer erneut starten
de|m_user_dirs|Benutzer und Verzeichnisse bereit (%s)
de|m_fetch|ToutWAF %s (%s) wird heruntergeladen
de|m_no_release|Der Release-Kanal ist nicht erreichbar (%s)
de|m_no_asset|ToutWAF %s hat kein FreeBSD-Build für %s: siehe docs/design/freebsd.md
de|m_sha_ok|SHA-256 geprüft
de|m_sha_bad|Das SHA-256 des Archivs stimmt nicht überein: Installation abgelehnt
de|m_sig_ok|Release-Signatur geprüft (Schlüssel %s)
de|m_sig_bad|Die Prüfung der Release-Signatur ist FEHLGESCHLAGEN: Installation abgelehnt
de|m_sig_missing|Das Release hat keine Signatur (SHA256SUMS.sig): Installation abgelehnt
de|m_sig_tool|Die Signatur kann nicht geprüft werden: openssl mit Ed25519 wird benötigt (im Zweifel abgelehnt)
de|m_installed|%s installiert
de|m_uptodate|%s ist bereits aktuell
de|m_helpers|Root-Helfer, rc.d-Skripte und Log-Rotation installiert
de|m_pf|pf: die ToutWAF-Anker wurden zu %s hinzugefügt (vorherige Datei als %s gesichert)
de|m_pf_same|pf: die ToutWAF-Anker sind schon in %s
de|m_pf_bad|pf hat die neue %s abgelehnt (%s): die vorherige Datei wurde zurückgelegt, pf blieb unverändert
de|m_cfg|Konfiguration geschrieben in %s
de|m_cfg_keep|Bestehende %s bleibt erhalten (neue Standardwerte in %s)
de|m_started|Dienste aktiviert und gestartet: %s
de|m_nostart|Dienste installiert, aber nicht gestartet (--no-start): service toutwaf_cp start
de|m_panel|Konsole: %s
de|m_setup_link|Einmaliger Einrichtungslink: %s
de|m_admin|Administrator: %s, Passwort: %s (wird nur einmal angezeigt, aufbewahren)
de|m_bootstrap_fail|Das Konsolenkonto konnte nicht erstellt werden: toutwaf-cp bootstrap ausführen, siehe %s
de|m_link_fail|Die Data Plane wurde nicht mit der Konsole verbunden: siehe %s
de|m_update_ok|Aktualisiert: %s
de|m_update_none|Bereits auf der neuesten Version (%s)
de|m_rollback|Die Aktualisierung ist fehlgeschlagen (%s): die vorherige Version wurde zurückgelegt
de|m_not_installed|ToutWAF ist hier nicht installiert (%s fehlt): Installer ohne --update starten
de|m_removed|ToutWAF entfernt; Konfiguration und Daten bleiben in %s (--purge löscht sie)
de|m_left_tunnels|WireGuard-Tunnel bleiben bestehen (sie gehören zur Konfiguration dieses Rechners): %s. Zum Entfernen: wg-quick down NAME; sysrc wireguard_interfaces-=NAME; rm /usr/local/etc/wireguard/NAME.conf
de|m_arm64|FreeBSD auf ARM64: für diese Architektur wird in dieser Version kein Release veröffentlicht (jedes Archiv enthält die Datenebene, die für FreeBSD ARM64 nicht gebaut wird). Verwenden Sie FreeBSD amd64 oder --tarball mit einem eigenen Build
de|m_removed_purge|ToutWAF samt Konfiguration, Daten und Logs entfernt
de|m_unknown_opt|Unbekannte Option: %s
de|m_bad_feature|Unbekannte Funktion: %s
de|m_bad_value|Ungültiger Wert für %s: %s
de|m_av_off|Das Antivirenprogramm wird nicht installiert: unter FreeBSD nicht angeboten
de|m_done|Fertig
it|m_title|Installer di ToutWAF per FreeBSD
it|m_not_freebsd|Questo installer è per FreeBSD (uname indica %s)
it|m_root|Eseguire come root (oppure usare --dry-run)
it|m_system|Sistema: FreeBSD ABI %s, funzioni: %s
it|m_dry|Prova a vuoto: nulla viene modificato
it|m_abi_unmirrored|L'ABI %s non è nel mirror (14 e 15, amd64 e aarch64): solo il repository FreeBSD
it|m_mirror_off|Repository di pacchetti ToutWAF disattivato: solo quello di FreeBSD
it|m_mirror_down|Il repository di pacchetti ToutWAF non risponde (%s): si usa quello di FreeBSD
it|m_mirror_ok|Origine dei pacchetti: repository ToutWAF (firmato, impronta della chiave incorporata), FreeBSD come ripiego
it|m_pkgs|Pacchetti: %s
it|m_pkg_fail|pkg install non è riuscito (vedi sopra): rilanciare con --no-mirror per usare solo FreeBSD
it|m_pkg_bootstrap|Installazione dello strumento pkg (bootstrap dal repository FreeBSD)
it|m_pkg_bootstrap_fail|Lo strumento pkg manca e non è stato possibile installarlo (vedi sopra): installarlo con pkg bootstrap e rilanciare questo installer
it|m_user_dirs|Utente e directory pronti (%s)
it|m_fetch|Download di ToutWAF %s (%s)
it|m_no_release|Canale di rilascio non raggiungibile (%s)
it|m_no_asset|ToutWAF %s non ha una build FreeBSD per %s: vedi docs/design/freebsd.md
it|m_sha_ok|SHA-256 verificato
it|m_sha_bad|Lo SHA-256 dell'archivio non corrisponde: installazione rifiutata
it|m_sig_ok|Firma della versione verificata (chiave %s)
it|m_sig_bad|La verifica della firma della versione è FALLITA: installazione rifiutata
it|m_sig_missing|La versione non ha firma (SHA256SUMS.sig): installazione rifiutata
it|m_sig_tool|Impossibile verificare la firma: serve openssl con Ed25519 (rifiuto per sicurezza)
it|m_installed|%s installato
it|m_uptodate|%s è già aggiornato
it|m_helpers|Helper root, script rc.d e rotazione dei log installati
it|m_pf|pf: le ancore di ToutWAF sono state aggiunte a %s (file precedente salvato come %s)
it|m_pf_same|pf: le ancore di ToutWAF sono già in %s
it|m_pf_bad|pf ha rifiutato il nuovo %s (%s): il file precedente è stato ripristinato e pf non è stato toccato
it|m_cfg|Configurazione scritta in %s
it|m_cfg_keep|%s esistente conservato (nuovi valori predefiniti in %s)
it|m_started|Servizi abilitati e avviati: %s
it|m_nostart|Servizi installati ma non avviati (--no-start): service toutwaf_cp start
it|m_panel|Console: %s
it|m_setup_link|Link di configurazione monouso: %s
it|m_admin|Amministratore: %s, password: %s (mostrata una sola volta, conservala)
it|m_bootstrap_fail|Impossibile creare l'account della console: eseguire toutwaf-cp bootstrap, vedi %s
it|m_link_fail|Il data plane non è stato collegato alla console: vedi %s
it|m_update_ok|Aggiornato: %s
it|m_update_none|Già alla versione più recente (%s)
it|m_rollback|L'aggiornamento non è riuscito (%s): la versione precedente è stata ripristinata
it|m_not_installed|ToutWAF non è installato qui (manca %s): eseguire l'installer senza --update
it|m_removed|ToutWAF rimosso; configurazione e dati restano in %s (--purge li elimina)
it|m_left_tunnels|Tunnel WireGuard lasciati al loro posto (sono configurazione di questa macchina): %s. Per rimuoverne uno: wg-quick down NOME; sysrc wireguard_interfaces-=NOME; rm /usr/local/etc/wireguard/NOME.conf
it|m_arm64|FreeBSD su ARM64: per questa architettura non viene pubblicata alcuna versione in questa versione (ogni archivio contiene il piano dati, che non viene compilato per FreeBSD ARM64). Usa FreeBSD amd64 oppure --tarball con una tua compilazione
it|m_removed_purge|ToutWAF rimosso con configurazione, dati e log
it|m_unknown_opt|Opzione sconosciuta: %s
it|m_bad_feature|Funzione sconosciuta: %s
it|m_bad_value|Valore non valido per %s: %s
it|m_av_off|L'antivirus non viene installato: non è offerto su FreeBSD
it|m_done|Fatto
pt|m_title|Instalador do ToutWAF para FreeBSD
pt|m_not_freebsd|Este instalador é para FreeBSD (o uname indica %s)
pt|m_root|Execute como root (ou use --dry-run)
pt|m_system|Sistema: FreeBSD ABI %s, funcionalidades: %s
pt|m_dry|Simulação: nada é alterado
pt|m_abi_unmirrored|A ABI %s não está no espelho (14 e 15, amd64 e aarch64): apenas o repositório FreeBSD
pt|m_mirror_off|Repositório de pacotes do ToutWAF desativado: apenas o do FreeBSD
pt|m_mirror_down|O repositório de pacotes do ToutWAF não responde (%s): usa-se o do FreeBSD
pt|m_mirror_ok|Origem dos pacotes: repositório do ToutWAF (assinado, impressão digital da chave incorporada), FreeBSD como alternativa
pt|m_pkgs|Pacotes: %s
pt|m_pkg_fail|pkg install falhou (veja acima): execute de novo com --no-mirror para usar só o FreeBSD
pt|m_pkg_bootstrap|Instalando a ferramenta pkg (bootstrap a partir do repositório do FreeBSD)
pt|m_pkg_bootstrap_fail|A ferramenta pkg não existe e não foi possível instalá-la (veja acima): instale-a com pkg bootstrap e execute este instalador de novo
pt|m_user_dirs|Utilizador e diretórios prontos (%s)
pt|m_fetch|A transferir o ToutWAF %s (%s)
pt|m_no_release|Não é possível aceder ao canal de versões (%s)
pt|m_no_asset|O ToutWAF %s não tem compilação FreeBSD para %s: veja docs/design/freebsd.md
pt|m_sha_ok|SHA-256 verificado
pt|m_sha_bad|O SHA-256 do arquivo não corresponde: instalação recusada
pt|m_sig_ok|Assinatura da versão verificada (chave %s)
pt|m_sig_bad|A verificação da assinatura da versão FALHOU: instalação recusada
pt|m_sig_missing|A versão não tem assinatura (SHA256SUMS.sig): instalação recusada
pt|m_sig_tool|Não é possível verificar a assinatura: é necessário openssl com Ed25519 (recusa por segurança)
pt|m_installed|%s instalado
pt|m_uptodate|%s já está atualizado
pt|m_helpers|Auxiliares root, scripts rc.d e rotação de logs instalados
pt|m_pf|pf: as âncoras do ToutWAF foram adicionadas a %s (ficheiro anterior guardado como %s)
pt|m_pf_same|pf: as âncoras do ToutWAF já estão em %s
pt|m_pf_bad|o pf rejeitou o novo %s (%s): o ficheiro anterior foi reposto e o pf não foi alterado
pt|m_cfg|Configuração escrita em %s
pt|m_cfg_keep|%s existente mantido (novos valores por omissão em %s)
pt|m_started|Serviços ativados e iniciados: %s
pt|m_nostart|Serviços instalados mas não iniciados (--no-start): service toutwaf_cp start
pt|m_panel|Consola: %s
pt|m_setup_link|Ligação de configuração de utilização única: %s
pt|m_admin|Administrador: %s, palavra-passe: %s (mostrada uma só vez, guarde-a)
pt|m_bootstrap_fail|Não foi possível criar a conta da consola: execute toutwaf-cp bootstrap, veja %s
pt|m_link_fail|O plano de dados não foi ligado à consola: veja %s
pt|m_update_ok|Atualizado: %s
pt|m_update_none|Já está na versão mais recente (%s)
pt|m_rollback|A atualização falhou (%s): a versão anterior foi reposta
pt|m_not_installed|O ToutWAF não está instalado aqui (falta %s): execute o instalador sem --update
pt|m_removed|ToutWAF removido; configuração e dados mantidos em %s (--purge remove-os)
pt|m_left_tunnels|Túneis WireGuard mantidos (fazem parte da configuração desta máquina): %s. Para remover um: wg-quick down NOME; sysrc wireguard_interfaces-=NOME; rm /usr/local/etc/wireguard/NOME.conf
pt|m_arm64|FreeBSD em ARM64: nenhuma versão é publicada para esta arquitetura nesta versão (cada arquivo contém o plano de dados, que não é compilado para FreeBSD ARM64). Use FreeBSD amd64 ou --tarball com uma compilação própria
pt|m_removed_purge|ToutWAF removido com a configuração, os dados e os logs
pt|m_unknown_opt|Opção desconhecida: %s
pt|m_bad_feature|Funcionalidade desconhecida: %s
pt|m_bad_value|Valor inválido para %s: %s
pt|m_av_off|O antivírus não é instalado: não é oferecido no FreeBSD
pt|m_done|Concluído
nl|m_title|ToutWAF-installatieprogramma voor FreeBSD
nl|m_not_freebsd|Dit installatieprogramma is voor FreeBSD (uname meldt %s)
nl|m_root|Voer uit als root (of gebruik --dry-run)
nl|m_system|Systeem: FreeBSD-ABI %s, functies: %s
nl|m_dry|Proefrun: er wordt niets gewijzigd
nl|m_abi_unmirrored|ABI %s wordt niet gespiegeld (14 en 15, amd64 en aarch64): alleen de FreeBSD-upstreamrepository
nl|m_mirror_off|ToutWAF-pakketrepository uitgeschakeld: alleen FreeBSD-upstream
nl|m_mirror_down|De ToutWAF-pakketrepository antwoordt niet (%s): de FreeBSD-upstreamrepository wordt gebruikt
nl|m_mirror_ok|Pakketbron: ToutWAF-repository (ondertekend, sleutelvingerafdruk ingebouwd), FreeBSD-upstream als terugval
nl|m_pkgs|Pakketten: %s
nl|m_pkg_fail|pkg install is mislukt (zie boven): start opnieuw met --no-mirror om alleen FreeBSD-upstream te gebruiken
nl|m_pkg_bootstrap|pkg wordt geïnstalleerd (bootstrap vanuit de FreeBSD-repository)
nl|m_pkg_bootstrap_fail|pkg ontbreekt en kon niet worden geïnstalleerd (zie boven): installeer het met pkg bootstrap en start dit installatieprogramma opnieuw
nl|m_user_dirs|Gebruiker en mappen gereed (%s)
nl|m_fetch|ToutWAF %s (%s) downloaden
nl|m_no_release|Het releasekanaal is niet bereikbaar (%s)
nl|m_no_asset|ToutWAF %s heeft geen FreeBSD-build voor %s: zie docs/design/freebsd.md
nl|m_sha_ok|SHA-256 gecontroleerd
nl|m_sha_bad|De SHA-256 van het archief komt niet overeen: installatie geweigerd
nl|m_sig_ok|Releasehandtekening gecontroleerd (sleutel %s)
nl|m_sig_bad|Controle van de releasehandtekening MISLUKT: installatie geweigerd
nl|m_sig_missing|De release heeft geen handtekening (SHA256SUMS.sig): installatie geweigerd
nl|m_sig_tool|De handtekening kan niet worden gecontroleerd: openssl met Ed25519 is nodig (bij twijfel geweigerd)
nl|m_installed|%s geïnstalleerd
nl|m_uptodate|%s is al up-to-date
nl|m_helpers|Root-helpers, rc.d-scripts en logrotatie geïnstalleerd
nl|m_pf|pf: de ToutWAF-ankers zijn toegevoegd aan %s (vorig bestand bewaard als %s)
nl|m_pf_same|pf: de ToutWAF-ankers staan al in %s
nl|m_pf_bad|pf weigerde de nieuwe %s (%s): het vorige bestand is teruggezet en pf is niet aangeraakt
nl|m_cfg|Configuratie geschreven in %s
nl|m_cfg_keep|Bestaande %s blijft behouden (nieuwe standaardwaarden in %s)
nl|m_started|Services ingeschakeld en gestart: %s
nl|m_nostart|Services geïnstalleerd maar niet gestart (--no-start): service toutwaf_cp start
nl|m_panel|Console: %s
nl|m_setup_link|Eenmalige installatielink: %s
nl|m_admin|Beheerder: %s, wachtwoord: %s (eenmalig getoond, bewaar het)
nl|m_bootstrap_fail|Het consoleaccount kon niet worden aangemaakt: voer toutwaf-cp bootstrap uit, zie %s
nl|m_link_fail|De data plane is niet aan de console gekoppeld: zie %s
nl|m_update_ok|Bijgewerkt: %s
nl|m_update_none|Al op de nieuwste versie (%s)
nl|m_rollback|De update is mislukt (%s): de vorige versie is teruggezet
nl|m_not_installed|ToutWAF is hier niet geïnstalleerd (%s ontbreekt): start het installatieprogramma zonder --update
nl|m_removed|ToutWAF verwijderd; configuratie en data blijven in %s (--purge verwijdert ze)
nl|m_left_tunnels|WireGuard-tunnels zijn blijven staan (ze horen bij de configuratie van deze machine): %s. Verwijderen: wg-quick down NAAM; sysrc wireguard_interfaces-=NAAM; rm /usr/local/etc/wireguard/NAAM.conf
nl|m_arm64|FreeBSD op ARM64: voor deze architectuur wordt in deze versie geen release gepubliceerd (elk archief bevat het dataplane, dat niet voor FreeBSD ARM64 wordt gebouwd). Gebruik FreeBSD amd64 of --tarball met een eigen build
nl|m_removed_purge|ToutWAF verwijderd met configuratie, data en logs
nl|m_unknown_opt|Onbekende optie: %s
nl|m_bad_feature|Onbekende functie: %s
nl|m_bad_value|Ongeldige waarde voor %s: %s
nl|m_av_off|De antivirus wordt niet geïnstalleerd: niet aangeboden op FreeBSD
nl|m_done|Klaar
ru|m_title|Установщик ToutWAF для FreeBSD
ru|m_not_freebsd|Этот установщик предназначен для FreeBSD (uname сообщает %s)
ru|m_root|Запустите от root (или используйте --dry-run)
ru|m_system|Система: FreeBSD ABI %s, возможности: %s
ru|m_dry|Пробный запуск: ничего не изменяется
ru|m_abi_unmirrored|ABI %s нет в зеркале (14 и 15, amd64 и aarch64): только репозиторий FreeBSD
ru|m_mirror_off|Репозиторий пакетов ToutWAF отключён: только репозиторий FreeBSD
ru|m_mirror_down|Репозиторий пакетов ToutWAF не отвечает (%s): используется репозиторий FreeBSD
ru|m_mirror_ok|Источник пакетов: репозиторий ToutWAF (с подписью, отпечаток ключа встроен), запасной — репозиторий FreeBSD
ru|m_pkgs|Пакеты: %s
ru|m_pkg_fail|pkg install завершилась с ошибкой (см. выше): повторите с --no-mirror, чтобы использовать только репозиторий FreeBSD
ru|m_pkg_bootstrap|Установка pkg (начальная загрузка из репозитория FreeBSD)
ru|m_pkg_bootstrap_fail|pkg отсутствует и не удалось его установить (см. выше): установите его командой pkg bootstrap и повторите запуск установщика
ru|m_user_dirs|Пользователь и каталоги готовы (%s)
ru|m_fetch|Загрузка ToutWAF %s (%s)
ru|m_no_release|Канал релизов недоступен (%s)
ru|m_no_asset|У ToutWAF %s нет сборки FreeBSD для %s: см. docs/design/freebsd.md
ru|m_sha_ok|SHA-256 проверен
ru|m_sha_bad|SHA-256 архива не совпадает: установка отклонена
ru|m_sig_ok|Подпись релиза проверена (ключ %s)
ru|m_sig_bad|Проверка подписи релиза НЕ ПРОЙДЕНА: установка отклонена
ru|m_sig_missing|У релиза нет подписи (SHA256SUMS.sig): установка отклонена
ru|m_sig_tool|Невозможно проверить подпись: нужен openssl с Ed25519 (по умолчанию отказ)
ru|m_installed|Установлено: %s
ru|m_uptodate|%s уже актуален
ru|m_helpers|Установлены root-помощники, скрипты rc.d и ротация журналов
ru|m_pf|pf: якоря ToutWAF добавлены в %s (прежний файл сохранён как %s)
ru|m_pf_same|pf: якоря ToutWAF уже есть в %s
ru|m_pf_bad|pf отклонил новый %s (%s): прежний файл возвращён, pf не изменялся
ru|m_cfg|Конфигурация записана в %s
ru|m_cfg_keep|Существующий %s сохранён (новые значения по умолчанию в %s)
ru|m_started|Службы включены и запущены: %s
ru|m_nostart|Службы установлены, но не запущены (--no-start): service toutwaf_cp start
ru|m_panel|Консоль: %s
ru|m_setup_link|Одноразовая ссылка настройки: %s
ru|m_admin|Администратор: %s, пароль: %s (показан один раз, сохраните)
ru|m_bootstrap_fail|Не удалось создать учётную запись консоли: выполните toutwaf-cp bootstrap, см. %s
ru|m_link_fail|Data plane не связан с консолью: см. %s
ru|m_update_ok|Обновлено: %s
ru|m_update_none|Уже установлена последняя версия (%s)
ru|m_rollback|Обновление не удалось (%s): прежняя версия возвращена
ru|m_not_installed|ToutWAF здесь не установлен (нет %s): запустите установщик без --update
ru|m_removed|ToutWAF удалён; настройки и данные сохранены в %s (--purge удаляет их)
ru|m_left_tunnels|Туннели WireGuard оставлены (это настройка этой машины): %s. Чтобы удалить: wg-quick down ИМЯ; sysrc wireguard_interfaces-=ИМЯ; rm /usr/local/etc/wireguard/ИМЯ.conf
ru|m_arm64|FreeBSD на ARM64: для этой архитектуры в этой версии релиз не публикуется (каждый архив содержит плоскость данных, которая не собирается для FreeBSD ARM64). Используйте FreeBSD amd64 или --tarball со своей сборкой
ru|m_removed_purge|ToutWAF удалён вместе с настройками, данными и журналами
ru|m_unknown_opt|Неизвестный параметр: %s
ru|m_bad_feature|Неизвестная возможность: %s
ru|m_bad_value|Недопустимое значение для %s: %s
ru|m_av_off|Антивирус не устанавливается: для FreeBSD он не предлагается
ru|m_done|Готово
zh|m_title|ToutWAF FreeBSD 安装程序
zh|m_not_freebsd|此安装程序仅适用于 FreeBSD（uname 返回 %s）
zh|m_root|请以 root 身份运行（或使用 --dry-run）
zh|m_system|系统：FreeBSD ABI %s，功能：%s
zh|m_dry|试运行：不做任何更改
zh|m_abi_unmirrored|镜像不含 ABI %s（14 与 15，amd64 与 aarch64）：仅使用 FreeBSD 官方仓库
zh|m_mirror_off|已禁用 ToutWAF 软件包仓库：仅使用 FreeBSD 官方仓库
zh|m_mirror_down|ToutWAF 软件包仓库无响应（%s）：改用 FreeBSD 官方仓库
zh|m_mirror_ok|软件包来源：ToutWAF 仓库（已签名，内置密钥指纹），FreeBSD 官方仓库作为备用
zh|m_pkgs|软件包：%s
zh|m_pkg_fail|pkg install 失败（见上文）：请加 --no-mirror 重试，仅使用 FreeBSD 官方仓库
zh|m_pkg_bootstrap|正在安装 pkg 工具（从 FreeBSD 仓库引导）
zh|m_pkg_bootstrap_fail|缺少 pkg 工具且无法引导安装（见上文）：请用 pkg bootstrap 安装后重新运行此安装程序
zh|m_user_dirs|用户和目录已就绪（%s）
zh|m_fetch|正在下载 ToutWAF %s（%s）
zh|m_no_release|无法访问发布通道（%s）
zh|m_no_asset|ToutWAF %s 没有适用于 %s 的 FreeBSD 构建：参见 docs/design/freebsd.md
zh|m_sha_ok|SHA-256 校验通过
zh|m_sha_bad|压缩包的 SHA-256 不匹配：拒绝安装
zh|m_sig_ok|已验证发布签名（密钥 %s）
zh|m_sig_bad|发布签名验证失败：拒绝安装
zh|m_sig_missing|该版本没有签名（SHA256SUMS.sig）：拒绝安装
zh|m_sig_tool|无法验证签名：需要支持 Ed25519 的 openssl（默认拒绝）
zh|m_installed|已安装 %s
zh|m_uptodate|%s 已是最新
zh|m_helpers|已安装 root 辅助程序、rc.d 脚本和日志轮转
zh|m_pf|pf：已将 ToutWAF 锚点添加到 %s（原文件保存为 %s）
zh|m_pf_same|pf：%s 中已有 ToutWAF 锚点
zh|m_pf_bad|pf 拒绝了新的 %s（%s）：已恢复原文件，pf 未被改动
zh|m_cfg|配置已写入 %s
zh|m_cfg_keep|保留现有的 %s（新的默认值在 %s）
zh|m_started|服务已启用并启动：%s
zh|m_nostart|服务已安装但未启动（--no-start）：service toutwaf_cp start
zh|m_panel|控制台：%s
zh|m_setup_link|一次性设置链接：%s
zh|m_admin|管理员：%s，密码：%s（仅显示一次，请保存）
zh|m_bootstrap_fail|无法创建控制台账户：请运行 toutwaf-cp bootstrap，参见 %s
zh|m_link_fail|数据平面未与控制台关联：参见 %s
zh|m_update_ok|已更新：%s
zh|m_update_none|已是最新版本（%s）
zh|m_rollback|更新失败（%s）：已恢复上一版本
zh|m_not_installed|此处未安装 ToutWAF（缺少 %s）：请不带 --update 运行安装程序
zh|m_removed|ToutWAF 已移除；配置和数据保留在 %s（--purge 将其删除）
zh|m_left_tunnels|WireGuard 隧道已保留（它们属于本机配置）：%s。移除方法：wg-quick down 名称；sysrc wireguard_interfaces-=名称；rm /usr/local/etc/wireguard/名称.conf
zh|m_arm64|ARM64 上的 FreeBSD：此版本不为该架构发布版本（每个归档都包含数据平面，而 FreeBSD ARM64 不构建数据平面）。请使用 FreeBSD amd64，或用 --tarball 指定自己的构建
zh|m_removed_purge|已移除 ToutWAF 及其配置、数据和日志
zh|m_unknown_opt|未知选项：%s
zh|m_bad_feature|未知功能：%s
zh|m_bad_value|%s 的值无效：%s
zh|m_av_off|未安装杀毒软件：FreeBSD 不提供
zh|m_done|完成
ar|m_title|مثبّت ToutWAF لنظام FreeBSD
ar|m_not_freebsd|هذا المثبّت لنظام FreeBSD فقط (uname يعيد %s)
ar|m_root|شغّل السكربت بصلاحيات root (أو استخدم --dry-run)
ar|m_system|النظام: FreeBSD ABI %s، الميزات: %s
ar|m_dry|تشغيل تجريبي: لن يتم تغيير أي شيء
ar|m_abi_unmirrored|ABI %s غير موجودة في المرآة (14 و15، amd64 وaarch64): مستودع FreeBSD الرسمي فقط
ar|m_mirror_off|مستودع حزم ToutWAF معطّل: مستودع FreeBSD فقط
ar|m_mirror_down|مستودع حزم ToutWAF لا يستجيب (%s): يُستخدم مستودع FreeBSD بدلا منه
ar|m_mirror_ok|مصدر الحزم: مستودع ToutWAF (موقّع وبصمة المفتاح مضمّنة) ومستودع FreeBSD احتياطا
ar|m_pkgs|الحزم: %s
ar|m_pkg_fail|فشل pkg install (انظر أعلاه): أعد التشغيل مع --no-mirror لاستخدام مستودع FreeBSD فقط
ar|m_pkg_bootstrap|جارٍ تثبيت أداة pkg (تهيئة من مستودع FreeBSD)
ar|m_pkg_bootstrap_fail|أداة pkg غير موجودة وتعذّر تثبيتها (انظر أعلاه): ثبّتها باستخدام pkg bootstrap ثم أعد تشغيل هذا المثبّت
ar|m_user_dirs|المستخدم والمجلدات جاهزة (%s)
ar|m_fetch|تنزيل ToutWAF %s (%s)
ar|m_no_release|تعذّر الوصول إلى قناة الإصدارات (%s)
ar|m_no_asset|لا يوجد إصدار FreeBSD من ToutWAF %s لـ %s: انظر docs/design/freebsd.md
ar|m_sha_ok|تم التحقق من SHA-256
ar|m_sha_bad|SHA-256 للأرشيف غير مطابق: تم رفض التثبيت
ar|m_sig_ok|تم التحقق من توقيع الإصدار (المفتاح %s)
ar|m_sig_bad|فشل التحقق من توقيع الإصدار: تم رفض التثبيت
ar|m_sig_missing|الإصدار بلا توقيع (SHA256SUMS.sig): تم رفض التثبيت
ar|m_sig_tool|تعذّر التحقق من التوقيع: يلزم openssl مع Ed25519 (يُرفض افتراضيا)
ar|m_installed|تم تثبيت %s
ar|m_uptodate|%s محدّث بالفعل
ar|m_helpers|تم تثبيت مساعدات root وسكربتات rc.d وتدوير السجلات
ar|m_pf|pf: أُضيفت مراسي ToutWAF إلى %s (حُفظ الملف السابق باسم %s)
ar|m_pf_same|pf: مراسي ToutWAF موجودة بالفعل في %s
ar|m_pf_bad|رفض pf الملف الجديد %s (%s): أُعيد الملف السابق ولم يُمسّ pf
ar|m_cfg|تمت كتابة الإعدادات في %s
ar|m_cfg_keep|تم الاحتفاظ بالملف %s الحالي (القيم الافتراضية الجديدة في %s)
ar|m_started|تم تفعيل الخدمات وتشغيلها: %s
ar|m_nostart|الخدمات مثبّتة لكن غير مشغّلة (--no-start): service toutwaf_cp start
ar|m_panel|لوحة التحكم: %s
ar|m_setup_link|رابط الإعداد لمرة واحدة: %s
ar|m_admin|المسؤول: %s، كلمة المرور: %s (تُعرض مرة واحدة، احتفظ بها)
ar|m_bootstrap_fail|تعذّر إنشاء حساب لوحة التحكم: شغّل toutwaf-cp bootstrap، انظر %s
ar|m_link_fail|لم يُربط مستوى البيانات بلوحة التحكم: انظر %s
ar|m_update_ok|تم التحديث: %s
ar|m_update_none|الإصدار الأحدث مثبّت بالفعل (%s)
ar|m_rollback|فشل التحديث (%s): أُعيد الإصدار السابق
ar|m_not_installed|ToutWAF غير مثبّت هنا (%s مفقود): شغّل المثبّت بدون --update
ar|m_removed|أُزيل ToutWAF؛ بقيت الإعدادات والبيانات في %s (--purge يحذفها)
ar|m_left_tunnels|تُركت أنفاق WireGuard كما هي (فهي من إعدادات هذا الجهاز): %s. للإزالة: wg-quick down الاسم؛ sysrc wireguard_interfaces-=الاسم؛ rm /usr/local/etc/wireguard/الاسم.conf
ar|m_arm64|FreeBSD على ARM64: لا يُنشر إصدار لهذه البنية في هذا الإصدار (كل أرشيف يحتوي على مستوى البيانات الذي لا يُبنى لـ FreeBSD ARM64). استخدم FreeBSD amd64 أو --tarball مع بناء خاص بك
ar|m_removed_purge|أُزيل ToutWAF مع إعداداته وبياناته وسجلاته
ar|m_unknown_opt|خيار غير معروف: %s
ar|m_bad_feature|ميزة غير معروفة: %s
ar|m_bad_value|قيمة غير صالحة لـ %s: %s
ar|m_av_off|لا يُثبّت مضاد الفيروسات: غير متاح على FreeBSD
ar|m_done|تم
TW_CATALOG
}
CATALOG="$(read_catalog)"
t() {   # t KEY [args...]: localized text with printf-style %s placeholders (English, then the key itself, when a language lacks it)
  _key="$1"; shift
  _line="$(printf '%s\n' "$CATALOG" | grep -m1 "^${LANG_CODE:-en}|$_key|" || true)"
  [ -n "$_line" ] || _line="$(printf '%s\n' "$CATALOG" | grep -m1 "^en|$_key|" || true)"
  _fmt="${_line#*|*|}"; [ -n "$_line" ] || _fmt="$_key"
  # shellcheck disable=SC2059
  printf -- "$_fmt" "$@"
}
say() { printf '%s\n' "$*"; }
info() { printf '  - %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'toutwaf-install: error: %s\n' "$*" >&2; exit 1; }
act() { if [ "$DRY" = 1 ]; then say "DRY-RUN: $*"; else "$@"; fi; }
p() { printf '%s' "$ROOT$1"; }

# language: --lang, else $LANG (fr_FR.UTF-8 -> fr), else English
detect_lang() {
  [ -n "$LANG_CODE" ] || LANG_CODE="$(printf '%s' "${LC_ALL:-${LANG:-en}}" | sed -E 's/^([a-z]{2}).*/\1/')"
  case "$LANG_CODE" in en|fr|es|de|it|pt|nl|ru|zh|ar) ;; *) LANG_CODE=en;; esac
}

# feature -> packages (generated from tools/pkglist.py of the mirror: each name is justified there)
pkgs_for() {
  case "$1" in
    core) echo "ca_root_nss curl bash jq sudo doas sqlite3 git-lite chrony gnupg openssl sshguard";;
    firewall) echo "dnsmasq unbound kea haproxy";;
    vpn) echo "wireguard-tools strongswan openvpn mpd5 ocserv openconnect";;
    antivirus) die "$(t m_av_off)";;
    backup) echo "restic rsync";;
    mail) echo "postfix dovecot rspamd opendkim nsd";;
    web) echo "nginx caddy py312-certbot py312-certbot-nginx py312-certbot-dns-cloudflare py312-certbot-dns-rfc2136 py312-certbot-dns-route53 py312-certbot-dns-digitalocean py312-certbot-dns-google py312-certbot-dns-ovh";;
    panel) echo "php84 php84-extensions mariadb1011-server mariadb1011-client";;
    database) echo "postgresql16-client postgresql17-client postgresql16-server postgresql17-server";;
    *) die "$(t m_bad_feature "$1")";;
  esac
}

# ---- embedded files -----------------------------------------------------------------------------------------------------------
emit_rc() {
  d="$1"; mkdir -p "$d"
  cat >"$d/toutwaf_dp" <<'EOF_DP'
#!/bin/sh
# PROVIDE: toutwaf_dp
# REQUIRE: NETWORKING pf toutwaf_cp
# KEYWORD: shutdown
#
# ToutWAF data plane (reverse proxy / WAF). rc.conf: toutwaf_dp_enable="YES"; toutwaf_home="/var/toutwaf" (default); toutwaf_dp_runuser="toutwaf".
# The program runs as an unprivileged user. Ports below 1024 are opened to that user by mac_portacl(4), set up by the installer
# (/etc/sysctl.conf, block "toutwaf-portacl").
#   service toutwaf_dp reload      read the policy again (SIGHUP)
#   service toutwaf_dp configtest  check the configuration

. /etc/rc.subr

name="toutwaf_dp"
rcvar="toutwaf_dp_enable"
desc="ToutWAF data plane (reverse proxy / WAF)"

# NOT named ${name}_user: rc.subr runs the whole command through su(1) as ${name}_user, which made the daemon(8) supervisor itself unprivileged and
# the restart of the child fail with "daemon: failed to set user environment" (found on FreeBSD 14.5). The supervisor stays root, daemon -u drops the child.
load_rc_config $name
: ${toutwaf_dp_enable:="NO"}
: ${toutwaf_home:="/var/toutwaf"}
: ${toutwaf_dp_runuser:="toutwaf"}

bin="${toutwaf_home}/bin/toutwaf-dp"
conf="${toutwaf_home}/conf/toutwaf-dp.yaml"
pidfile="/var/run/toutwaf/toutwaf-dp-daemon.pid"
childpid="/var/run/toutwaf/toutwaf-dp.pid"
procname="/usr/sbin/daemon"
command="/usr/sbin/daemon"
command_args="-f -r -R 1 -P ${pidfile} -p ${childpid} -u ${toutwaf_dp_runuser} -t toutwaf-dp -o ${toutwaf_home}/logs/toutwaf-dp.log ${bin} --config ${conf} run"
extra_commands="reload configtest"
start_precmd="toutwaf_dp_prestart"
reload_cmd="toutwaf_dp_reload"
configtest_cmd="toutwaf_dp_configtest"

toutwaf_dp_prestart()
{
	install -d -o "${toutwaf_dp_runuser}" -g toutwaf -m 0750 /var/run/toutwaf "${toutwaf_home}/logs"
	toutwaf_dp_configtest
}

toutwaf_dp_configtest()
{
	"${bin}" --config "${conf}" check-config
}

toutwaf_dp_reload()
{
	if [ -r "${childpid}" ] && kill -0 "$(cat "${childpid}")" 2>/dev/null; then
		kill -HUP "$(cat "${childpid}")"
	else
		echo "${name} is not running"
		return 1
	fi
}

run_rc_command "$1"
EOF_DP
  cat >"$d/toutwaf_cp" <<'EOF_CP'
#!/bin/sh
# PROVIDE: toutwaf_cp
# REQUIRE: NETWORKING pf
# KEYWORD: shutdown
#
# ToutWAF control plane (console and API). rc.conf: toutwaf_cp_enable="YES"; toutwaf_home="/var/toutwaf" (default); toutwaf_cp_runuser="toutwaf".
# The program runs as an unprivileged user; the root work (firewall, VPN, jobs, clock, updates) is done by toutwaf_helpers.

. /etc/rc.subr

name="toutwaf_cp"
rcvar="toutwaf_cp_enable"
desc="ToutWAF control plane (console and API)"

# NOT named ${name}_user: rc.subr runs the whole command through su(1) as ${name}_user, which made the daemon(8) supervisor itself unprivileged and
# the restart of the child fail with "daemon: failed to set user environment" (found on FreeBSD 14.5). The supervisor stays root, daemon -u drops the child.
load_rc_config $name
: ${toutwaf_cp_enable:="NO"}
: ${toutwaf_home:="/var/toutwaf"}
: ${toutwaf_cp_runuser:="toutwaf"}

[ -r "${toutwaf_home}/conf/cp.env" ] && . "${toutwaf_home}/conf/cp.env"
: ${toutwaf_cp_args:="${TOUTWAF_CP_ARGS:---config ${toutwaf_home}/conf/toutwaf-cp.yaml}"}

pidfile="/var/run/toutwaf/toutwaf-cp-daemon.pid"
procname="/usr/sbin/daemon"
command="/usr/sbin/daemon"
command_args="-f -r -R 2 -P ${pidfile} -u ${toutwaf_cp_runuser} -t toutwaf-cp -o ${toutwaf_home}/logs/toutwaf-cp.log ${toutwaf_home}/bin/toutwaf-cp ${toutwaf_cp_args}"
start_precmd="toutwaf_cp_prestart"

toutwaf_cp_prestart()
{
	install -d -o "${toutwaf_cp_runuser}" -g toutwaf -m 0750 /var/run/toutwaf "${toutwaf_home}/logs"
}

run_rc_command "$1"
EOF_CP
  cat >"$d/toutwaf_helpers" <<'EOF_HELPERS'
#!/bin/sh
# PROVIDE: toutwaf_helpers
# REQUIRE: NETWORKING pf toutwaf_cp
# KEYWORD: shutdown
#
# The root helpers of ToutWAF (firewall, VPN, scheduled jobs, clock, updates). One root daemon that watches the request files of the control
# plane: it replaces the systemd path units of Linux. rc.conf: toutwaf_helpers_enable="YES"; toutwaf_home="/var/toutwaf" (default).

. /etc/rc.subr

name="toutwaf_helpers"
rcvar="toutwaf_helpers_enable"
desc="ToutWAF root helpers (request files of the control plane)"

load_rc_config $name
: ${toutwaf_helpers_enable:="NO"}
: ${toutwaf_home:="/var/toutwaf"}

pidfile="/var/run/toutwaf_helpers.pid"
procname="/usr/sbin/daemon"
command="/usr/sbin/daemon"
command_args="-f -r -R 5 -P ${pidfile} -o /var/log/toutwaf-helpers.log ${toutwaf_home}/bin/toutwaf-helperd"

run_rc_command "$1"
EOF_HELPERS
  chmod 0755 "$d/toutwaf_dp" "$d/toutwaf_cp" "$d/toutwaf_helpers"
}
emit_helpers() {   # DIR: the root helpers and the daemon, with the two directories filled in
  d="$1"; mkdir -p "$d"
  cat >"$d/toutwaf-fw" <<'EOF_H1'
#!/bin/sh
# toutwaf-fw-proto: 1
#
# toutwaf-fw apply              (root; toutwaf_helpers) perform the pending @DATA_DIR@/fw-request
# toutwaf-fw rollback TRIAL     put back the rules of a trial that was not confirmed (a daemon(8) timer started by "apply" runs it)
# toutwaf-fw boot               (root; toutwaf_helpers, at start) load the rules the console confirmed
# toutwaf-fw reload             (root; toutwaf_helpers, when an address or an interface appears) load the loaded rules again, unchanged,
#                               so that pf expands `self` anew
#
# The Firewall module of the console builds a pf ruleset for ONE anchor of its own (toutwaf); the control plane runs without any privilege, so
# this helper loads it. The request and the files in it are written by the unprivileged service account, so for root they are untrusted
# input. All the work is done by `toutwafctl fw-host`, which checks them again: the request carries a configuration, never a script (root
# renders the ruleset itself and refuses anything that is not exactly what the renderer writes), the lock-out guard runs again on the root
# side, the new rules stay on trial with a timer that puts the previous ones back unless the console confirms.
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
[ "$(id -u)" -eq 0 ] || { echo "toutwaf-fw must run as root" >&2; exit 1; }
CTL="$BIN_DIR/toutwafctl"
[ -x "$CTL" ] || { echo "toutwaf-fw: $CTL is missing" >&2; exit 1; }
case "${1:-}" in
  apply) exec "$CTL" fw-host apply --data-dir "$DATA_DIR";;
  rollback)
    printf '%s' "${2:-}" | grep -Eq '^[0-9a-f]{32}$' || { echo "toutwaf-fw: invalid trial" >&2; exit 2; }
    exec "$CTL" fw-host rollback --id "$2";;
  boot) exec "$CTL" fw-host boot --data-dir "$DATA_DIR";;
  reload) exec "$CTL" fw-host reload;;
  *) echo "usage: toutwaf-fw apply|rollback TRIAL|boot|reload" >&2; exit 2;;
esac
EOF_H1
  cat >"$d/toutwaf-vpn" <<'EOF_H2'
#!/bin/sh
# toutwaf-vpn-proto: 1
#
# toutwaf-vpn apply              (root; toutwaf_helpers) perform the pending @DATA_DIR@/vpn-request
# toutwaf-vpn rollback RECORD    put back a change whose trial ran out (a daemon(8) timer started by "apply" runs it)
# toutwaf-vpn boot               (root; toutwaf_helpers, at start) load the NAT anchor again: pf rules do not survive a reboot
#
# The VPN module of the console generates WireGuard files; this helper puts them in /usr/local/etc/wireguard, starts or stops the tunnel with
# wg-quick(8), keeps rc.conf in step and reads the state of the tunnels (@DATA_DIR@/vpn-status.json, without any key). The request and the files
# in it are written by the unprivileged service account, so for root they are untrusted input. All the work is done by `toutwafctl vpn-host`,
# which checks them again (destinations derived from the validated record id and interface name, an allow list of directives, a file that
# ToutWAF did not write is renamed before it is replaced, the route to the administrator is checked before and after).
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
[ "$(id -u)" -eq 0 ] || { echo "toutwaf-vpn must run as root" >&2; exit 1; }
CTL="$BIN_DIR/toutwafctl"
[ -x "$CTL" ] || { echo "toutwaf-vpn: $CTL is missing" >&2; exit 1; }
NAT_FILE="${TOUTWAF_VPN_NAT_FILE:-/var/db/toutwaf-vpn/nat.pf}"
case "${1:-}" in
  apply) exec "$CTL" vpn-host apply --data-dir "$DATA_DIR";;
  rollback)
    printf '%s' "${2:-}" | grep -Eq '^vp[su]_[0-9a-f]{16}$' || { echo "toutwaf-vpn: invalid record" >&2; exit 2; }
    exec "$CTL" vpn-host rollback --id "$2";;
  boot)
    [ -f "$NAT_FILE" ] || exit 0
    exec pfctl -a toutwaf_vpn -f "$NAT_FILE";;
  *) echo "usage: toutwaf-vpn apply|rollback RECORD|boot" >&2; exit 2;;
esac
EOF_H2
  cat >"$d/toutwaf-jobs" <<'EOF_H3'
#!/bin/sh
# toutwaf-jobs-proto: 1
#
# toutwaf-jobs apply            (root; toutwaf_helpers) run the pending @DATA_DIR@/jobs-request
#
# The scheduled tasks of the console can ask for a privileged job. The control plane runs without any privilege, so it leaves a small request
# file (JOB, VERB, DAYS) and this helper runs it. All the work is done by `toutwafctl jobs-host`, which checks it again: the verb must be one
# of a FIXED list written in the program (log rotation with newsyslog(8), and the power verbs of the console: restart the data plane, restart
# ToutWAF, stop the control plane, restart the machine), the command line of each verb is written there, a request cannot name a program, a
# path, an option or a service; the answer goes back in @DATA_DIR@/jobs/<job>.res.json.
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
[ "$(id -u)" -eq 0 ] || { echo "toutwaf-jobs must run as root" >&2; exit 1; }
CTL="$BIN_DIR/toutwafctl"
[ -x "$CTL" ] || { echo "toutwaf-jobs: $CTL is missing" >&2; exit 1; }
case "${1:-}" in
  apply) exec "$CTL" jobs-host apply --data-dir "$DATA_DIR";;
  *) echo "usage: toutwaf-jobs apply" >&2; exit 2;;
esac
EOF_H3
  cat >"$d/toutwaf-time" <<'EOF_H4'
#!/bin/sh
# toutwaf-time-proto: 1
#
# toutwaf-time apply                      (root; toutwaf_helpers) perform the pending @DATA_DIR@/time-request, answer in @DATA_DIR@/time-result.json
# toutwaf-time status                     print the clock of the machine as key=value lines (reads only)
# toutwaf-time set-timezone ZONE          IANA name of the zoneinfo database (Europe/Paris)
# toutwaf-time set-ntp on|off             switch the NTP client on or off (ntpd, or chronyd when it is the one installed)
# toutwaf-time set-ntp-servers [HOST...]  1 to 8 host names or addresses for the NTP client; none = the default servers of the system
# toutwaf-time set-time RFC3339           set the clock (refused while NTP is on, or outside 2026-01-01 .. 2100-01-01)
#
# Same protocol as the Linux helper (hostctl/timehost.go), same checks, FreeBSD tools: tzsetup(8) files, sysrc(8), service(8), ntpd(8) and
# chronyd(8), date(1). Every value of the request is checked again here; nothing goes through a shell or eval.
set -u
DATA_DIR='@DATA_DIR@'
ETC="${TOUTWAF_ETC:-/etc}"; ZONEINFO="${TOUTWAF_ZONEINFO:-/usr/share/zoneinfo}"
LOCALETC="${TOUTWAF_LOCALETC:-/usr/local/etc}"
REQ="$DATA_DIR/time-request"; RES="$DATA_DIR/time-result.json"
MIN_EPOCH=1767225600; MAX_EPOCH=4102444800   # 2026-01-01 .. 2100-01-01 (UTC)
MAX_SERVERS=8
have() { command -v "$1" >/dev/null 2>&1; }

# ---- validation (never trust a request) ---------------------------------------------------------------------------------------
valid_zone() {
  z="$1"
  [ "${#z}" -ge 1 ] && [ "${#z}" -le 64 ] || return 1
  printf '%s' "$z" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9_+-]*(/[A-Za-z0-9][A-Za-z0-9_+-]*){0,2}$' || return 1
  case "$(printf '%s' "$z" | tr 'A-Z' 'a-z')" in local|posixrules|localtime|factory|posix/*|right/*) return 1;; esac
  [ -f "$ZONEINFO/$z" ] || return 1
  [ "$(head -c4 "$ZONEINFO/$z" 2>/dev/null)" = TZif ]
}
valid_host() {
  h="$1"
  [ "${#h}" -ge 1 ] && [ "${#h}" -le 253 ] || return 1
  printf '%s' "$h" | grep -Eq '^[0-9.]+$' && { printf '%s' "$h" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || return 1
    for o in $(printf '%s' "$h" | tr '.' ' '); do [ "$o" -le 255 ] || return 1; done; return 0; }
  case "$h" in *:*) printf '%s' "$h" | grep -Eq '^[0-9A-Fa-f:]{2,45}$' && case "$h" in *:::*|*::*::*) false;; *:*:*) true;; *) false;; esac; return;; esac
  printf '%s' "$h" | grep -Eq '^([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)*[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$'
}
EPOCH=0
valid_time() {
  t="$1"
  printf '%s' "$t" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,9})?(Z|[+-][0-9]{2}:[0-9]{2})$' || return 1
  # RFC 3339 -> epoch with the date(1) of FreeBSD: -j -f wants the zone as +hhmm, so "Z" and "+hh:mm" are converted first; the fraction is dropped
  z="$(printf '%s' "$t" | sed -E -n 's/.*(Z|[+-][0-9][0-9]:[0-9][0-9])$/\1/p')"
  [ -n "$z" ] || return 1
  base="$(printf '%s' "$t" | sed -E 's/\.[0-9]+(Z|[+-][0-9][0-9]:[0-9][0-9])$/\1/; s/(Z|[+-][0-9][0-9]:[0-9][0-9])$//')"
  case "$z" in Z) zz="+0000";; *) zz="$(printf '%s' "$z" | tr -d ':')";; esac
  EPOCH="$(date -j -f '%Y-%m-%dT%H:%M:%S%z' "$base$zz" +%s 2>/dev/null)" || return 1
  printf '%s' "$EPOCH" | grep -Eq '^[0-9]+$' && [ "$EPOCH" -ge "$MIN_EPOCH" ] && [ "$EPOCH" -le "$MAX_EPOCH" ]
}

# ---- the NTP client ----------------------------------------------------------------------------------------------------------
ntp_backend() {
  if [ -n "${TOUTWAF_NTP_BACKEND:-}" ]; then echo "$TOUTWAF_NTP_BACKEND"; return; fi   # test hook
  if have chronyd && [ -f "$LOCALETC/chrony.conf" ] && [ "$(sysrc -n chronyd_enable 2>/dev/null)" = YES ]; then echo chronyd; return; fi
  if have chronyd && ! [ -f "$ETC/ntp.conf" ]; then echo chronyd; return; fi
  if [ -x /usr/sbin/ntpd ]; then echo ntpd; return; fi
  echo none
}
ntp_conf() { case "$1" in chronyd) echo "$LOCALETC/chrony.conf";; *) echo "$ETC/ntp.conf";; esac; }
BEGIN='# BEGIN toutwaf-time (generated, do not edit)'; END='# END toutwaf-time'
current_servers() {
  f="$(ntp_conf "$(ntp_backend)")"
  [ -f "$f" ] || return 0
  sed -E -n 's/^[[:space:]]*(server|pool)[[:space:]]+([^[:space:]]+).*/\2/p' "$f" | tr '\n' ' ' | sed 's/ $//'
}
cmd_status() {
  tz=""; [ -f /var/db/zoneinfo ] && tz="$(head -n1 /var/db/zoneinfo | tr -d '\000-\037')"
  b="$(ntp_backend)"; en=no
  case "$b" in ntpd) [ "$(sysrc -n ntpd_enable 2>/dev/null)" = YES ] && en=yes;; chronyd) [ "$(sysrc -n chronyd_enable 2>/dev/null)" = YES ] && en=yes;; esac
  sync=no
  if [ "$b" = ntpd ] && have ntpq && ntpq -c rv 2>/dev/null | grep -q 'leap_none'; then sync=yes; fi
  if [ "$b" = chronyd ] && have chronyc && chronyc tracking 2>/dev/null | grep -q 'Leap status *: Normal'; then sync=yes; fi
  printf 'timezone=%s\nntp=%s\nntp_synchronized=%s\ncan_ntp=%s\nrtc_in_local_tz=no\nutc_time=%s\nntp_backend=%s\nntp_servers=%s\n' \
    "$tz" "$en" "$sync" "$([ "$b" = none ] && echo no || echo yes)" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$b" "$(current_servers)"
}
cmd_set_timezone() {
  valid_zone "${1:-}" || { echo "refused: not a time zone of the zoneinfo database" >&2; return 2; }
  tmp="$ETC/localtime.toutwaf.$$"
  cp "$ZONEINFO/$1" "$tmp" && chmod 0644 "$tmp" && mv -f "$tmp" "$ETC/localtime" || { rm -f "$tmp"; echo "could not write $ETC/localtime" >&2; return 1; }
  mkdir -p "$(dirname "${TOUTWAF_ZONEFILE:-/var/db/zoneinfo}")"
  printf '%s\n' "$1" >"${TOUTWAF_ZONEFILE:-/var/db/zoneinfo}"
  echo "time zone set to $1"
}
cmd_set_ntp() {
  case "${1:-}" in on|off) ;; *) echo "refused: on or off" >&2; return 2;; esac
  b="$(ntp_backend)"
  [ "$b" != none ] || { echo "no NTP client (ntpd or chronyd) on this machine" >&2; return 1; }
  if [ "$1" = on ]; then
    sysrc "${b}_enable=YES" >/dev/null && { [ "$b" != ntpd ] || sysrc ntpd_sync_on_start=YES >/dev/null; } && service "$b" restart
  else
    sysrc "${b}_enable=NO" >/dev/null; service "$b" onestop
  fi
}
cmd_set_ntp_servers() {
  n=$#
  [ "$n" -le "$MAX_SERVERS" ] || { echo "refused: at most $MAX_SERVERS servers" >&2; return 2; }
  for s in "$@"; do valid_host "$s" || { echo "refused: not a host name or an address" >&2; return 2; }; done
  b="$(ntp_backend)"
  [ "$b" != none ] || { echo "no NTP client (ntpd or chronyd) on this machine" >&2; return 1; }
  f="$(ntp_conf "$b")"
  [ -f "$f" ] || : >"$f"
  tmp="$f.toutwaf.$$"
  # the block of ours is replaced; the other lines stay as they are, and the servers outside the block are commented out while ours exist
  awk -v b="$BEGIN" -v e="$END" 'BEGIN{skip=0} $0==b{skip=1;next} $0==e{skip=0;next} !skip{print}' "$f" >"$tmp"
  if [ "$n" -gt 0 ]; then
    sed -E 's/^[[:space:]]*(server|pool)[[:space:]]/#toutwaf-off \1 /' "$tmp" >"$tmp.2" && mv -f "$tmp.2" "$tmp"
    { printf '%s\n' "$BEGIN"; for s in "$@"; do printf '%s %s iburst\n' "$([ "$b" = chronyd ] && echo server || echo pool)" "$s"; done; printf '%s\n' "$END"; } >>"$tmp"
  else
    sed 's/^#toutwaf-off //' "$tmp" >"$tmp.2" && mv -f "$tmp.2" "$tmp"
  fi
  mv -f "$tmp" "$f" || { rm -f "$tmp"; return 1; }
  [ "$(sysrc -n "${b}_enable" 2>/dev/null)" = YES ] && service "$b" restart || true
}
cmd_set_time() {
  valid_time "${1:-}" || { echo "refused: not an RFC 3339 time between 2026-01-01 and 2100-01-01" >&2; return 2; }
  b="$(ntp_backend)"
  if [ "$b" != none ] && [ "$(sysrc -n "${b}_enable" 2>/dev/null)" = YES ]; then echo "refused: NTP is on: switch it off first" >&2; return 2; fi
  date -u -r "$EPOCH" '+%Y%m%d%H%M.%S' | { read -r w; date -u "$w" >/dev/null; }
}

# ---- apply: one request of the console -----------------------------------------------------------------------------------------
jesc() { printf '%s' "$1" | tr -d '\000-\037' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | cut -c1-1500; }
answer() {   # ID ACTION CODE OUTPUT
  ok=false; [ "$3" = 0 ] && ok=true
  tmp="$RES.$$"
  printf '{"id":"%s","action":"%s","ok":%s,"code":%s,"output":"%s"}\n' "$(jesc "$1")" "$(jesc "$2")" "$ok" "$3" "$(jesc "$4")" >"$tmp" && chmod 0644 "$tmp" && mv -f "$tmp" "$RES"
}
do_apply() {
  if [ ! -e "$REQ" ] && [ ! -L "$REQ" ]; then return 0; fi
  if [ -L "$REQ" ] || [ ! -f "$REQ" ]; then rm -f "$REQ"; answer "" "" 2 "refused: the request is not a plain file of the service account"; return 2; fi
  [ "$(wc -c <"$REQ")" -le 4096 ] || { rm -f "$REQ"; answer "" "" 2 "refused: the request is too large"; return 2; }
  R_PROTO=""; R_ID=""; R_ACTION=""; R_TZ=""; R_NTP=""; R_SERVERS=""; R_TIME=""
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      PROTO=*) R_PROTO="${line#PROTO=}";; ID=*) R_ID="${line#ID=}";; ACTION=*) R_ACTION="${line#ACTION=}";;
      TZ=*) R_TZ="${line#TZ=}";; NTP=*) R_NTP="${line#NTP=}";; SERVERS=*) R_SERVERS="${line#SERVERS=}";; TIME=*) R_TIME="${line#TIME=}";;
    esac
  done <"$REQ"
  rm -f "$REQ"
  if [ "$R_PROTO" != 1 ] || ! printf '%s' "$R_ID" | grep -Eq '^[0-9a-f]{16}$'; then answer "" "" 2 "refused: unknown request"; return 2; fi
  case "$R_ACTION" in
    set-timezone) out="$(cmd_set_timezone "$R_TZ" 2>&1)"; code=$?;;
    set-ntp) out="$(cmd_set_ntp "$R_NTP" 2>&1)"; code=$?;;
    set-ntp-servers) # shellcheck disable=SC2086
      set -f; out="$(cmd_set_ntp_servers $R_SERVERS 2>&1)"; code=$?; set +f;;
    set-time) out="$(cmd_set_time "$R_TIME" 2>&1)"; code=$?;;
    *) out="refused: unknown action"; code=2;;
  esac
  answer "$R_ID" "$R_ACTION" "$code" "$out"
  return 0
}

[ "$(id -u)" -eq 0 ] || [ -n "${TOUTWAF_TEST_NOROOT:-}" ] || { echo "toutwaf-time must run as root" >&2; exit 1; }
case "${1:-}" in
  apply) do_apply;;
  status) cmd_status;;
  set-timezone) [ "$#" = 2 ] || { echo "usage: toutwaf-time set-timezone ZONE" >&2; exit 2; }; cmd_set_timezone "$2";;
  set-ntp) [ "$#" = 2 ] || { echo "usage: toutwaf-time set-ntp on|off" >&2; exit 2; }; cmd_set_ntp "$2";;
  set-ntp-servers) shift; cmd_set_ntp_servers "$@";;
  set-time) [ "$#" = 2 ] || { echo "usage: toutwaf-time set-time RFC3339" >&2; exit 2; }; cmd_set_time "$2";;
  *) echo "usage: toutwaf-time apply|status|set-timezone ZONE|set-ntp on|off|set-ntp-servers [HOST...]|set-time RFC3339" >&2; exit 2;;
esac
EOF_H4
  cat >"$d/toutwaf-upgrade" <<'EOF_H5'
#!/bin/sh
# toutwaf-upgrade-proto: 2
#
# toutwaf-upgrade request   (called by toutwaf-dp with TW_DESIRED_ENGINE_VERSION) record a data-plane upgrade request
# toutwaf-upgrade apply     (root; toutwaf_helpers) perform the pending @DATA_DIR@/upgrade-request: run the installer again with --update
# toutwaf-upgrade recover   (root; at start) say how an update that was interrupted ended (see below)
#
# The console's "Updates" button writes @DATA_DIR@/upgrade-request (KEY=VALUE, the same file as on Linux: PROTO, COMPONENT, CHANNEL, VERSION or
# "latest", ALLOW_DOWNGRADE, JOB, EXTRAS_ONLY); toutwaf_helpers starts this helper as root. On FreeBSD an update is the installer run again
# (`toutwaf-install --update`): it downloads the release, verifies the Ed25519 signature of SHA256SUMS and the SHA-256 of the archive, keeps the
# previous programs as *.prev, restarts the services, and puts the previous version back when the health check fails.
#
# Like the Linux helper, this one tells the console what is happening: @DATA_DIR@/upgrade-status (STATE=queued|running|succeeded|failed|rolled_back,
# PHASE, FROM, TO, JOB, STARTED, FINISHED, HEARTBEAT, MESSAGE), @DATA_DIR@/upgrade.log and @DATA_DIR@/upgrade-installer.log. Everything in the
# request is untrusted (the service account wrote it): it is read once, each value is validated again, and a version is a number, never a path or
# an option. Not offered on FreeBSD, said in the status rather than ignored: a downgrade (ALLOW_DOWNGRADE=1) and the extras-only mode (there are no
# extras for FreeBSD).
#
# The installer restarts toutwaf_helpers, the daemon that started this helper: the installer is therefore started apart (daemon(8)), so that the
# restart of its parent does not stop it, and this helper waits for it through a status file. If this helper is stopped all the same, `recover`
# (run when toutwaf_helpers starts again) writes the outcome from what the installer left.
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
REQ="$DATA_DIR/upgrade-request"; STATUS="$DATA_DIR/upgrade-status"; LOGF="$DATA_DIR/upgrade.log"; INSTLOG="$DATA_DIR/upgrade-installer.log"
CONF_DIR="$(dirname "$BIN_DIR")/conf"
STATE_DIR="${TOUTWAF_UPGRADE_STATE:-/var/db/toutwaf-upgrade}"
OUT="$STATE_DIR/installer.out"; RCF="$STATE_DIR/installer.rc"; PIDF="$STATE_DIR/installer.pid"
VERSION_RE='^(0|[1-9][0-9]{0,8})(\.(0|[1-9][0-9]{0,8})){2,3}(-(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)(\.(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?$'   # the shared grammar: dot separated identifiers, no leading zero on a number
valid_version() { case "$1" in *[!0-9A-Za-z.-]*) return 1;; esac; [ "${#1}" -le 60 ] || return 1; printf '%s' "$1" | grep -Eq "$VERSION_RE" || return 1; case "$1" in *-*) [ "${#1}" -le 60 ] && pre="${1#*-}"; [ "${#pre}" -le 41 ];; esac; }
valid_request_version() { [ "$1" = latest ] || valid_version "$1"; }
valid_channel() { [ "$1" = stable ] || [ "$1" = dev ]; }
valid_comp() { [ "$1" = all ] || [ "$1" = cp ] || [ "$1" = dp ]; }
valid_job() { [ -z "$1" ] || { [ "${#1}" -le 64 ] && printf '%s' "$1" | grep -Eq '^[A-Za-z0-9_-]+$'; }; }

S_STATE=""; S_PHASE=""; S_CHANNEL=""; S_FROM=""; S_TO=""; S_JOB=""; S_MSG=""; S_STARTED=""; S_FINISHED=""
PLOG=""; PRIV=""

# put_file DEST: stdin becomes DEST, a new file of root's renamed over the name: a link left there by the service account is replaced, never followed
put_file() {
  t="$(mktemp "$DATA_DIR/.upg.XXXXXX")" || return 1
  cat >"$t" && chmod 0644 "$t" && mv -f "$t" "$1" || { rm -f "$t"; return 1; }
}
write_status() {
  { printf 'STATE=%s\nPHASE=%s\nCHANNEL=%s\nFROM=%s\nTO=%s\nFROM_BUILD=\nTO_BUILD=\nJOB=%s\nSTARTED=%s\nFINISHED=%s\nHEARTBEAT=%s\n' \
      "$S_STATE" "$S_PHASE" "$S_CHANNEL" "$S_FROM" "$S_TO" "$S_JOB" "$S_STARTED" "$S_FINISHED" "$(date +%s)"
    printf 'MESSAGE=%s\n' "$(printf '%s' "$S_MSG" | tr -d '\000-\037' | cut -c1-300)"; } | put_file "$STATUS"
}
plog() { [ -z "$PLOG" ] || { printf '%s %s\n' "$(date +%H:%M:%S)" "$*" >>"$PLOG"; put_file "$LOGF" <"$PLOG" 2>/dev/null; }; }
jlog() { printf 'toutwaf-upgrade: %s\n' "$*" >&2; logger -t toutwaf-upgrade -p daemon.err -- "$*" 2>/dev/null || true; }
cur_version() { [ -x "$BIN_DIR/toutwaf-cp" ] && "$BIN_DIR/toutwaf-cp" version 2>/dev/null | awk 'NR==1{print $2}'; }
fail() { S_STATE=failed; S_PHASE=Failed; S_MSG="${1:-the update failed}"; S_FINISHED="$(date +%s)"; write_status; plog "ERROR $S_MSG"; jlog "ERROR $S_MSG"; exit 1; }
req_get() { sed -n "s/^$1=//p" "$PRIV" 2>/dev/null | tail -n1 | tr -d '\r'; }

# take_request: a regular file with one name, of at most 4 KiB, that nobody but its owner can write (no link, no FIFO, no device) is copied to
# PRIV and removed. 0 taken, 1 none, 2 refused.
take_request() {
  [ -e "$REQ" ] || [ -L "$REQ" ] || return 1
  m="$(stat -f '%HT|%l|%Lp|%z' "$REQ" 2>/dev/null)" || { rm -f "$REQ"; return 2; }
  IFS='|' read -r type nlink mode size <<EOF_M
$m
EOF_M
  if [ "$type" != "Regular File" ] || [ "$nlink" != 1 ] || [ "$size" -gt 4096 ] || [ $(( 0$mode & 022 )) -ne 0 ]; then rm -f "$REQ"; return 2; fi
  head -c 4096 "$REQ" >"$PRIV" 2>/dev/null; rc=$?
  rm -f "$REQ"
  return "$rc"
}

# finish RC: the outcome of the installer, as the console reads it
finish() {
  rc="$1"
  tail -n 60 "$OUT" 2>/dev/null | put_file "$INSTLOG" 2>/dev/null
  tail -n 30 "$OUT" 2>/dev/null | while IFS= read -r l; do plog "$l"; done
  S_TO="$(cur_version)"; [ -n "$S_TO" ] || S_TO="${S_TO:-$ver}"; S_FINISHED="$(date +%s)"
  if [ "$rc" = 0 ]; then
    S_STATE=succeeded; S_PHASE=Done; S_MSG=""; plog "update finished: now running $S_TO"
  else
    m="$(grep -iE 'error|fail|did not|refus|checksum|signature' "$OUT" 2>/dev/null | tail -n1)"
    S_MSG="${m:-installer exited with status $rc}"
    if grep -qi 'previous version was put back\|rolled back to the previous version' "$OUT" 2>/dev/null; then S_STATE=rolled_back; else S_STATE=failed; fi
    S_PHASE=Failed; plog "ERROR update failed (rc=$rc): $S_MSG"; jlog "ERROR update failed (rc=$rc): $S_MSG"
  fi
  write_status
}

ver=""
case "${1:-request}" in
  request)
    v="${TW_DESIRED_ENGINE_VERSION:-latest}"; [ -n "$v" ] || v=latest
    valid_request_version "$v" || { echo "toutwaf-upgrade: invalid version '$v'" >&2; exit 1; }
    umask 027
    printf 'PROTO=2\nCOMPONENT=dp\nCHANNEL=stable\nVERSION=%s\nALLOW_DOWNGRADE=0\nJOB=\n' "$v" >"$REQ.tmp" && mv -f "$REQ.tmp" "$REQ"
    echo "toutwaf-upgrade: upgrade to $v requested (applied by toutwaf_helpers)";;
  recover)
    # a status left at "queued" or "running" by a machine or a helper that stopped in the middle of an update: say how it ended, so the console does
    # not wait for ever
    [ -f "$STATUS" ] || exit 0
    st="$(sed -n 's/^STATE=//p' "$STATUS" | head -n1)"
    case "$st" in queued|running) ;; *) exit 0;; esac
    S_CHANNEL="$(sed -n 's/^CHANNEL=//p' "$STATUS" | head -n1)"; S_FROM="$(sed -n 's/^FROM=//p' "$STATUS" | head -n1)"
    S_JOB="$(sed -n 's/^JOB=//p' "$STATUS" | head -n1)"; S_STARTED="$(sed -n 's/^STARTED=//p' "$STATUS" | head -n1)"
    S_PHASE="Done"; ver="$(sed -n 's/^TO=//p' "$STATUS" | head -n1)"
    PLOG="$(mktemp "$STATE_DIR/log.XXXXXX" 2>/dev/null)" || PLOG=""
    [ -z "$PLOG" ] || cp "$LOGF" "$PLOG" 2>/dev/null
    if [ -f "$RCF" ]; then finish "$(cat "$RCF" 2>/dev/null || echo 1)"; rm -f "$PLOG"; exit 0; fi
    # the installer may still be running (its parent daemon was restarted by it): leave the status alone, the helper that waits writes the outcome
    if [ -f "$PIDF" ] && kill -0 "$(cat "$PIDF" 2>/dev/null)" 2>/dev/null; then rm -f "$PLOG"; exit 0; fi
    S_STATE=failed; S_PHASE=Failed; S_TO="$(cur_version)"; S_FINISHED="$(date +%s)"
    S_MSG="the update was interrupted (the machine or the helper stopped); the installer puts the previous programs back when its health check fails: check 'toutwafctl doctor'"
    write_status; plog "ERROR $S_MSG"; rm -f "$PLOG"; exit 0;;
  apply)
    [ "$(id -u)" -eq 0 ] || { echo "toutwaf-upgrade apply must run as root" >&2; exit 1; }
    [ -e "$REQ" ] || [ -L "$REQ" ] || exit 0
    mkdir -p "$STATE_DIR" && chmod 0700 "$STATE_DIR" || exit 1
    PRIV="$(mktemp "$STATE_DIR/req.XXXXXX")"; PLOG="$(mktemp "$STATE_DIR/log.XXXXXX")"
    take_request; trc=$?
    [ "$trc" -ne 1 ] || { rm -f "$PRIV" "$PLOG"; exit 0; }
    S_STARTED="$(date +%s)"; S_STATE=running; S_PHASE="Checking the request"; S_FROM="$(cur_version)"
    [ "$trc" -eq 0 ] || fail "invalid update request: the file was refused (it must be a plain file, not writable by anyone else, 4 KiB at most)"
    if grep -q '=' "$PRIV"; then
      comp="$(req_get COMPONENT)"; chan="$(req_get CHANNEL)"; ver="$(req_get VERSION)"; dg="$(req_get ALLOW_DOWNGRADE)"; job="$(req_get JOB)"; xonly="$(req_get EXTRAS_ONLY)"
    else   # protocol 1: one line holding the version
      ver="$(head -n1 "$PRIV" | tr -d '\r')"; comp=dp; chan=stable; dg=0; job=""; xonly=""
    fi
    : >"$PLOG"; put_file "$LOGF" </dev/null; put_file "$INSTLOG" </dev/null
    S_JOB="$job"; S_CHANNEL="$chan"; S_TO="$ver"
    { valid_comp "$comp" && valid_channel "$chan" && valid_request_version "$ver" && valid_job "$job"; } || { S_JOB=""; fail "invalid update request"; }
    write_status
    plog "update requested: component=$comp channel=$chan version=$ver"
    if [ "$dg" = 1 ]; then fail "a downgrade is not offered on FreeBSD (run the installer by hand with --version). Nothing was changed"; fi
    if [ "$xonly" = 1 ]; then
      S_STATE=succeeded; S_PHASE=Done; S_MSG="there are no extras for FreeBSD: nothing to install"; S_FINISHED="$(date +%s)"; write_status; plog "$S_MSG"; exit 0
    fi
    INST="$BIN_DIR/toutwaf-install"
    [ -x "$INST" ] || fail "the installer $INST is missing: run the installer once more by hand"
    set -- --update --yes --no-packages --component "$comp" --channel "$chan"   # the programs only: the packages are the business of the system updates page, and an unreachable repository (pkg waits minutes) must not hold the button
    [ "$ver" = latest ] || set -- "$@" --version "$ver"
    # the base address the installation was made from (installer.conf, written by the installer): an http(s) address, nothing else
    base="$(sed -n 's/^BASE_URL=//p' "$CONF_DIR/installer.conf" 2>/dev/null | head -n1 | tr -d '\r"'"'"'')"
    case "$base" in http://*|https://*) case "$base" in *[!A-Za-z0-9._~:/?#@!$\&=+%,-]*) ;; *) set -- "$@" --base-url "$base";; esac;; esac
    S_PHASE="Running the installer"; write_status
    rm -f "$OUT" "$RCF"
    # apart from this process tree: the installer restarts toutwaf_helpers, which started this helper
    daemon -f -p "$PIDF" -o "$OUT" /bin/sh -c 'sh "$0" "$@"; echo $? >"'"$RCF"'"' "$INST" "$@"
    i=0
    while [ ! -f "$RCF" ]; do
      sleep 5; i=$((i + 5))
      write_status; [ -s "$OUT" ] && tail -n 60 "$OUT" | put_file "$INSTLOG" 2>/dev/null
      if [ "$i" -ge 1800 ]; then
        S_STATE=failed; S_PHASE=Failed; S_MSG="the installer did not finish within 30 minutes"; S_FINISHED="$(date +%s)"; write_status; plog "ERROR $S_MSG"; exit 1
      fi
    done
    rc="$(cat "$RCF" 2>/dev/null || echo 1)"
    finish "$rc"
    rm -f "$PRIV" "$PLOG" "$PIDF"
    exit "$rc";;
  *) echo "usage: toutwaf-upgrade request|apply|recover" >&2; exit 2;;
esac
EOF_H5
  cat >"$d/toutwaf-helperd" <<'EOF_H6'
#!/bin/sh
# toutwaf-helperd: the root helpers of ToutWAF on FreeBSD, run by toutwaf_helpers (rc.d).
#
# On Linux the control plane (an unprivileged user, in a sandbox) leaves a small request file in its data directory and a systemd path unit
# starts the root helper that treats it. FreeBSD has no path units: this one root daemon takes their place. It looks every second for the
# request files, runs the helper each one is for, and nothing else:
#
#     fw-request -> toutwaf-fw apply        vpn-request  -> toutwaf-vpn apply    jobs-request -> toutwaf-jobs apply
#     time-request -> toutwaf-time apply    upgrade-request -> toutwaf-upgrade apply
#
# It never reads a request itself (the helpers do, and treat it as untrusted input), never passes anything from a request to a command, and
# starts a helper only for a file of that name in that directory. At start it runs the boot steps the units of Linux have: the confirmed
# firewall rules and the NAT anchor of the VPN are loaded again (pf rules do not survive a reboot), an interrupted update is settled.
#
# pf expands `self` (the addresses of this machine) when the rules are loaded. So the daemon also watches the addresses and interfaces of the
# machine: when they change (a WireGuard interface comes up, a DHCP lease gives another address) and the console has confirmed firewall
# rules, it has them loaded again unchanged (toutwaf-fw reload), so the policy block covers the new address.
#
# Environment (tests): DATA_DIR, BIN_DIR, TOUTWAF_HELPERD_INTERVAL (seconds), TOUTWAF_HELPERD_ONCE=1 (boot steps, one pass, exit),
# TOUTWAF_HELPERD_ADDRSIG (a command whose output changes when an address or an interface changes; default: ifconfig).
set -u
DATA_DIR="${DATA_DIR:-@DATA_DIR@}"; BIN_DIR="${BIN_DIR:-@BIN_DIR@}"
INTERVAL="${TOUTWAF_HELPERD_INTERVAL:-1}"
log() { printf '%s toutwaf-helperd: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

helper_for() {   # request file name -> helper
  case "$1" in
    fw-request) echo toutwaf-fw;; vpn-request) echo toutwaf-vpn;; jobs-request) echo toutwaf-jobs;;
    time-request) echo toutwaf-time;; upgrade-request) echo toutwaf-upgrade;; *) return 1;;
  esac
}

boot_steps() {
  [ -f "$DATA_DIR/firewall/toutwaf-fw.nft" ] && [ -x "$BIN_DIR/toutwaf-fw" ] && { "$BIN_DIR/toutwaf-fw" boot || log "toutwaf-fw boot failed (status $?)"; }
  [ -x "$BIN_DIR/toutwaf-vpn" ] && { "$BIN_DIR/toutwaf-vpn" boot || log "toutwaf-vpn boot failed (status $?)"; }
  [ -x "$BIN_DIR/toutwaf-upgrade" ] && { "$BIN_DIR/toutwaf-upgrade" recover || log "toutwaf-upgrade recover failed (status $?)"; }
  return 0
}

pass() {
  slow=0
  for req in fw-request vpn-request jobs-request time-request upgrade-request; do
    [ -e "$DATA_DIR/$req" ] || [ -L "$DATA_DIR/$req" ] || continue
    h="$(helper_for "$req")" || continue
    if [ ! -x "$BIN_DIR/$h" ]; then log "$req is waiting but $BIN_DIR/$h is missing"; slow=1; continue; fi
    "$BIN_DIR/$h" apply || log "$h apply failed (status $?)"
    # a helper takes its request away; one that did not (it failed before reading it) would be started again every second
    if [ -e "$DATA_DIR/$req" ] || [ -L "$DATA_DIR/$req" ]; then slow=1; fi
  done
  return $slow
}

addr_sig() {   # the interfaces and their addresses, without counters or flags that change by themselves
  if [ -n "${TOUTWAF_HELPERD_ADDRSIG:-}" ]; then sh -c "$TOUTWAF_HELPERD_ADDRSIG" 2>/dev/null; return; fi
  ifconfig -a 2>/dev/null | awk '/^[a-z0-9_.]+:/ { sub(/:.*/, ""); print; next } /^[ \t]+inet6? / { print $1, $2 }' | cksum
}
LAST_SIG=""; TICK=0; RELOAD_FAILS=0
watch_addresses() {   # every 5 passes at most: the addresses changed -> the confirmed rules are loaded again
  TICK=$((TICK + 1)); [ "$TICK" -ge 5 ] || return 0; TICK=0
  [ -f "$DATA_DIR/firewall/toutwaf-fw.nft" ] && [ -x "$BIN_DIR/toutwaf-fw" ] || return 0
  sig="$(addr_sig)"
  if [ -z "$LAST_SIG" ]; then LAST_SIG="$sig"; return 0; fi
  [ "$sig" = "$LAST_SIG" ] && return 0
  log "an address or an interface changed: loading the firewall rules again"
  if "$BIN_DIR/toutwaf-fw" reload; then LAST_SIG="$sig"; RELOAD_FAILS=0
  else   # another firewall operation may hold the lock for a moment: try again at the next look, three times, then give this change up
    RELOAD_FAILS=$((RELOAD_FAILS + 1)); log "toutwaf-fw reload failed (attempt $RELOAD_FAILS)"
    [ "$RELOAD_FAILS" -lt 3 ] || { LAST_SIG="$sig"; RELOAD_FAILS=0; }
  fi
}

boot_steps
LAST_SIG="$(addr_sig)"
if [ -n "${TOUTWAF_HELPERD_ONCE:-}" ]; then pass; exit 0; fi
log "watching $DATA_DIR"
while :; do
  if pass; then sleep "$INTERVAL"; else sleep 5; fi
  watch_addresses
done
EOF_H6
  for f in toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-upgrade toutwaf-helperd; do
    sed -e "s|@DATA_DIR@|$DATA_DIR|g" -e "s|@BIN_DIR@|$BIN_DIR|g" "$d/$f" >"$d/$f.tmp" && mv -f "$d/$f.tmp" "$d/$f"
    chmod 0755 "$d/$f"
  done
}

# ---- options -------------------------------------------------------------------------------------------------------------------
need_value() { [ $# -ge 2 ] || { detect_lang; die "$(t m_bad_value "$1" "")"; }; }
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1;; --yes|-y) YES=1;; --no-mirror) MIRROR=0;; --packages-only) PKGONLY=1;; --no-packages) NOPKG=1;;
    --no-agent) NO_AGENT=1; WITH_AGENT=0;; --agent) WITH_AGENT=1; NO_AGENT=0;;
    --no-start) NOSTART=1;; --no-portacl) NOPORTACL=1;; --no-pf) NOPF=1;;
    --update) ACTION=update;; --uninstall) ACTION=uninstall;; --purge) PURGE=1;;
    --features) need_value "$@"; shift; FEATURES="$1"; FEAT_GIVEN=1;; --repo-url) need_value "$@"; shift; REPO_BASE="$1";;
    --channel) need_value "$@"; shift; CHANNEL="$1";; --version) need_value "$@"; shift; WANT_VERSION="$1";;
    --tarball) need_value "$@"; shift; TARBALL="$1";; --base-url) need_value "$@"; shift; BASE_URL="$1";;
    --lang) need_value "$@"; shift; LANG_CODE="$1";; --home) need_value "$@"; shift; HOME_DIR="$1";;
    --component) need_value "$@"; shift; COMPONENT="$1";;
    --cp-url) need_value "$@"; shift; CP_URL="$1";; --enroll-token) need_value "$@"; shift; ENROLL_TOKEN="$1";; --cp-ca) need_value "$@"; shift; CP_CA="$1";;
    --public-host) need_value "$@"; shift; PUBLIC_HOST="$1";;
    --cp-port) need_value "$@"; shift; CP_PORT="$1";; --http-port) need_value "$@"; shift; HTTP_PORT="$1";; --https-port) need_value "$@"; shift; HTTPS_PORT="$1";;
    --emit-rc) need_value "$@"; shift; EMIT="$1";; --emit-helpers) need_value "$@"; shift; EMIT_HELPERS="$1";;
    -h|--help) sed -n '2,32p' "$0"; exit 0;;
    *) detect_lang; die "$(t m_unknown_opt "$1")";;
  esac; shift
done
detect_lang
BIN_DIR="$HOME_DIR/bin"; CONF_DIR="$HOME_DIR/conf"; DATA_DIR="$HOME_DIR/data"; LOG_DIR="$HOME_DIR/logs"
SVC_USER="toutwaf"
printf '%s' "$HOME_DIR" | grep -Eq '^/[A-Za-z0-9_./-]+$' || die "$(t m_bad_value --home "$HOME_DIR")"
for _n in "$CP_PORT" "$HTTP_PORT" "$HTTPS_PORT"; do
  { printf '%s' "$_n" | grep -Eq '^[0-9]{1,5}$' && [ "$_n" -ge 1 ] && [ "$_n" -le 65535 ]; } || die "$(t m_bad_value port "$_n")"
done
case "$COMPONENT" in all|cp|dp) ;; *) die "$(t m_bad_value --component "$COMPONENT")";; esac
[ -z "$CHANNEL" ] || case "$CHANNEL" in stable|dev) ;; *) die "$(t m_bad_value --channel "$CHANNEL")";; esac
[ -z "$WANT_VERSION" ] || { case "$WANT_VERSION" in *[!0-9A-Za-z.-]*) false;; *) true;; esac && printf '%s' "$WANT_VERSION" | grep -Eq '^(0|[1-9][0-9]{0,8})(\.(0|[1-9][0-9]{0,8})){2,3}(-dev(\.[1-9][0-9]{0,8})?)?$'; } || die "$(t m_bad_value --version "$WANT_VERSION")"
[ -z "$EMIT" ] || { emit_rc "$EMIT"; exit 0; }
[ -z "$EMIT_HELPERS" ] || { emit_helpers "$EMIT_HELPERS"; exit 0; }

# ---- platform ------------------------------------------------------------------------------------------------------------------
[ "$(uname -s)" = FreeBSD ] || die "$(t m_not_freebsd "$(uname -s)")"
[ "$DRY" = 1 ] || [ "$(id -u)" = 0 ] || die "$(t m_root)"
ABI="$(pkg config ABI 2>/dev/null || true)"
[ -n "$ABI" ] || ABI="FreeBSD:$(freebsd-version -u 2>/dev/null | cut -d. -f1):$(uname -p | sed 's/arm64/aarch64/')"
MAJOR="$(printf '%s' "$ABI" | cut -d: -f2)"; ARCH="$(printf '%s' "$ABI" | cut -d: -f3)"
case "$ARCH" in amd64) ARCHN=amd64;; aarch64|arm64) ARCHN=arm64;; *) ARCHN="$ARCH";; esac
# an update keeps the features the machine was installed with (installer.conf), unless it is told others: it must not pull in the packages of a feature that was never chosen
if [ "$ACTION" = update ] && [ "$FEAT_GIVEN" = 0 ] && [ -r "$(p "$HOME_DIR/conf/installer.conf")" ]; then
  _f="$(sed -n 's/^FEATURES=//p' "$(p "$HOME_DIR/conf/installer.conf")" | head -n1 | tr -cd 'a-z,')"
  [ -z "$_f" ] || FEATURES="$_f"
fi
say "$(t m_title)"
say "$(t m_system "$ABI" "$FEATURES")"
[ "$DRY" = 0 ] || say "$(t m_dry)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/toutwaf-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT INT TERM

# ---- helpers -------------------------------------------------------------------------------------------------------------------
dl() {   # dl URL DEST: a short timeout, three tries; file:// works too
  _u="$1"; _d="$2"; _i=1
  while [ "$_i" -le 3 ]; do
    if fetch -q -T "$TIMEOUT" -o "$_d" "$_u" 2>/dev/null; then return 0; fi
    _i=$((_i + 1))
  done
  return 1
}
sha256_of() {
  if command -v sha256 >/dev/null 2>&1; then sha256 -q "$1"
  elif command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  else openssl dgst -sha256 -r "$1" | awk '{print $1}'; fi
}
write_if_absent() {   # DEST MODE OWNER:GROUP (content on stdin): an existing file is kept, the new defaults go to DEST.dist
  _dest="$1"; _mode="$2"; _own="$3"
  if [ -e "$_dest" ]; then
    cat >"$_dest.dist"; chmod "$_mode" "$_dest.dist"; chown "$_own" "$_dest.dist" 2>/dev/null || true
    info "$(t m_cfg_keep "$_dest" "$_dest.dist")"
    return 0
  fi
  cat >"$_dest"; chmod "$_mode" "$_dest"; chown "$_own" "$_dest" 2>/dev/null || true
  info "$(t m_cfg "$_dest")"
}
json_str() { printf '%s' "$JSON" | tr -d '\n' | sed -E -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -n1; }

# ---- uninstall -----------------------------------------------------------------------------------------------------------------
pf_remove_blocks() {   # FILE: the managed blocks of ToutWAF are taken out
  [ -f "$1" ] || return 0
  awk '/^# BEGIN toutwaf( |$)/{skip=1} /^# BEGIN toutwaf-filter( |$)/{skip=1} !skip{print} /^# END toutwaf(-filter)?( |$)/{skip=0}' "$1" >"$1.toutwaf.tmp" && mv -f "$1.toutwaf.tmp" "$1"
}
do_uninstall() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: stop and disable toutwaf_helpers toutwaf_dp toutwaf_cp, remove the rc.d scripts, the pf anchors, the programs and the helpers"; return 0; fi
  for s in toutwaf_helpers toutwaf_dp toutwaf_cp; do service "$s" onestop >/dev/null 2>&1 || true; sysrc -x "${s}_enable" >/dev/null 2>&1 || true; done
  # the agent this installer put on the node with it (node_agent_step) leaves with the node; an agent installed another way is not touched
  if [ -z "$ROOT" ] && [ -f "$CONF_DIR/agent-by-installer" ] && [ -x /usr/local/sbin/toutwaf-agent ]; then
    if [ "$PURGE" = 1 ]; then /usr/local/sbin/toutwaf-agent uninstall --purge >/dev/null 2>&1 || true; else /usr/local/sbin/toutwaf-agent uninstall >/dev/null 2>&1 || true; fi
    rm -f "$CONF_DIR/agent-by-installer"
  fi
  for a in toutwaf toutwaf_vpn toutwaf_agent; do pfctl -a "$a" -F all >/dev/null 2>&1 || true; done
  pf_remove_blocks "$(p /etc/pf.conf)"
  if [ -z "$ROOT" ] && pfctl -s info 2>/dev/null | grep -q 'Status: Enabled'; then pfctl -f /etc/pf.conf >/dev/null 2>&1 || true; fi
  for f in toutwaf_dp toutwaf_cp toutwaf_helpers; do rm -f "$(p "/usr/local/etc/rc.d/$f")"; done
  for b in toutwafctl toutwaf-cp toutwaf-dp toutwaf-upgrade toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-install toutwaf-helperd; do
    rm -f "$(p "$BIN_DIR/$b")" "$(p "$BIN_DIR/$b.prev")" "$(p "/usr/local/bin/$b")"
  done
  rm -f "$(p /usr/local/etc/newsyslog.conf.d/toutwaf.conf)"
  # mac_portacl(4): the block of sysctl.conf, the rules and the reserved ports as FreeBSD has them by default (found left behind on a real FreeBSD 14.5)
  if [ -f "$(p /etc/sysctl.conf)" ] && grep -q '^# BEGIN toutwaf-portacl' "$(p /etc/sysctl.conf)"; then
    awk '/^# BEGIN toutwaf-portacl/{skip=1} !skip{print} /^# END toutwaf-portacl/{skip=0}' "$(p /etc/sysctl.conf)" >"$(p /etc/sysctl.conf).toutwaf.tmp" && mv -f "$(p /etc/sysctl.conf).toutwaf.tmp" "$(p /etc/sysctl.conf)"
    if [ -z "$ROOT" ]; then sysctl security.mac.portacl.rules= net.inet.ip.portrange.reservedhigh=1023 >/dev/null 2>&1 || true; fi
    sysrc kld_list-=mac_portacl >/dev/null 2>&1 || true
  fi
  sysrc -x toutwaf_home >/dev/null 2>&1 || true
  # WireGuard tunnels made from the console are configuration of the machine (/usr/local/etc/wireguard, wireguard_enable): they are NOT removed, and the
  # user is told which ones are left and how to take them away
  left=""
  for c in "$(p /usr/local/etc/wireguard)"/*.conf; do [ -f "$c" ] && left="$left $(basename "$c" .conf)"; done
  [ -z "$left" ] || say "$(t m_left_tunnels "${left# }")"
  rm -rf "$(p /var/lib/toutwaf-fw)" "$(p /var/lib/toutwaf-vpn)" "$(p /var/db/toutwaf-vpn)" "$(p /var/run/toutwaf)"
  if [ "$PURGE" = 1 ]; then
    rm -rf "$(p "$HOME_DIR")"
    if pw usershow "$SVC_USER" >/dev/null 2>&1; then pw userdel "$SVC_USER" >/dev/null 2>&1 || true; fi
    if pw groupshow "$SVC_USER" >/dev/null 2>&1; then pw groupdel "$SVC_USER" >/dev/null 2>&1 || true; fi
    say "$(t m_removed_purge)"
  else
    say "$(t m_removed "$HOME_DIR")"
  fi
}
if [ "$ACTION" = uninstall ]; then do_uninstall; say "$(t m_done)"; exit 0; fi
if [ "$ACTION" = update ] && [ "$DRY" = 0 ] && [ ! -x "$(p "$BIN_DIR/toutwaf-cp")" ] && [ ! -x "$(p "$BIN_DIR/toutwaf-dp")" ]; then die "$(t m_not_installed "$BIN_DIR")"; fi

# ---- 1. package sources: ToutWAF first, FreeBSD upstream as fallback ------------------------------------------------------------
PKGETC="$(p /usr/local/etc/pkg)"
URL="${REPO_BASE%/}/$MAJOR/$ARCH"
setup_pkg_sources() {
  case "$MAJOR:$ARCH" in 14:amd64|15:amd64|14:aarch64|15:aarch64) ;; *) say "$(t m_abi_unmirrored "$ABI")"; MIRROR=0;; esac
  if [ "$MIRROR" = 0 ]; then say "$(t m_mirror_off)"; return 0; fi
  reach=0
  if [ "$DRY" = 1 ]; then say "DRY-RUN: would probe $URL/meta.conf (timeout ${TIMEOUT}s) and enable the ToutWAF repository when it answers"; reach=1
  elif fetch -q -T "$TIMEOUT" -o /dev/null "$URL/meta.conf" 2>/dev/null; then reach=1
  else say "$(t m_mirror_down "$URL")"; fi
  [ "$reach" = 1 ] || return 0
  act mkdir -p "$PKGETC/repos" "$PKGETC/fingerprints/toutwaf/trusted"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: write $PKGETC/repos/toutwaf.conf (url $URL, signature_type fingerprints, priority 10) and the embedded fingerprint $REPO_FPR"
  else
    printf 'toutwaf: {\n  url: "%s",\n  mirror_type: "none",\n  signature_type: "fingerprints",\n  fingerprints: "/usr/local/etc/pkg/fingerprints/toutwaf",\n  priority: 10,\n  enabled: yes\n}\n' "$URL" >"$PKGETC/repos/toutwaf.conf"
    printf 'function: "sha256"\nfingerprint: "%s"\n' "$REPO_FPR" >"$PKGETC/fingerprints/toutwaf/trusted/toutwaf"
  fi
  say "$(t m_mirror_ok)"
}
install_packages() {
  setup_pkg_sources
  LIST=""
  for f in $(printf '%s' "$FEATURES" | tr ',' ' '); do LIST="$LIST $(pkgs_for "$f")"; done
  # shellcheck disable=SC2086
  LIST="$(printf '%s\n' $LIST | sort -u | tr '\n' ' ')"
  say "$(t m_pkgs "$LIST")"
  # a fresh FreeBSD has only the /usr/sbin/pkg stub, which refuses to run without a terminal: bootstrap the real tool first (found on the real VM image)
  if [ "$DRY" = 1 ]; then say "DRY-RUN: pkg bootstrap when /usr/local/sbin/pkg is missing"
  elif ! pkg -N >/dev/null 2>&1; then
    say "$(t m_pkg_bootstrap)"
    env ASSUME_ALWAYS_YES=yes pkg bootstrap -f || die "$(t m_pkg_bootstrap_fail)"
  fi
  act pkg update -f
  if [ "$DRY" = 1 ]; then say "DRY-RUN: pkg install -y $LIST"
  else
    # a package missing from the ToutWAF repository (PostgreSQL server: its dependency llvm19 is too large to mirror) comes from the upstream repository
    # shellcheck disable=SC2086
    pkg install -y $LIST || die "$(t m_pkg_fail)"
  fi
}
if [ "$NOPKG" = 0 ]; then
  if [ "$ACTION" = update ]; then
    # an update is about the programs: a package repository that cannot be reached (a network that is down, a certificate) must not stop it. The
    # packages are tried, and what failed is said. (Found by running the console's Updates button on a real FreeBSD.)
    ( install_packages ) || warn "the packages could not be updated (see above); the programs are updated all the same"
  else
    install_packages
  fi
fi
[ "$PKGONLY" = 1 ] && { say "$(t m_done)"; exit 0; }

# ---- 2. user, directories ------------------------------------------------------------------------------------------------------
setup_user_dirs() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: pw groupadd/useradd $SVC_USER (no login shell, home $HOME_DIR), create $HOME_DIR/{bin,conf,data,logs} and the state directories of the helpers"; return 0; fi
  pw groupshow "$SVC_USER" >/dev/null 2>&1 || pw groupadd "$SVC_USER"
  pw usershow "$SVC_USER" >/dev/null 2>&1 || pw useradd "$SVC_USER" -g "$SVC_USER" -d "$HOME_DIR" -s /usr/sbin/nologin -c "ToutWAF"
  mkdir -p "$(p "$BIN_DIR")" "$(p "$CONF_DIR")" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")" "$(p /var/run/toutwaf)"
  chmod 0755 "$(p "$HOME_DIR")" "$(p "$BIN_DIR")"; chmod 0750 "$(p "$CONF_DIR")" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")"
  chown "root:$SVC_USER" "$(p "$CONF_DIR")" 2>/dev/null || true
  chown "$SVC_USER:$SVC_USER" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")" "$(p /var/run/toutwaf)" 2>/dev/null || true
  # the state directories of the root helpers: root only, outside the data directory the service account can write
  for d in /var/lib/toutwaf-fw /var/lib/toutwaf-vpn /var/db/toutwaf-vpn; do mkdir -p "$(p "$d")"; chmod 0700 "$(p "$d")"; done
  info "$(t m_user_dirs "$HOME_DIR")"
}
setup_user_dirs

# ---- 3. the release --------------------------------------------------------------------------------------------------------------
release_pubkey_file() {   # prints the path of the Ed25519 public key as DER (SubjectPublicKeyInfo)
  k="${TOUTWAF_RELEASE_PUBKEY:-}"
  if [ -z "$k" ] && [ -r "$(p "$CONF_DIR/release.pub")" ]; then k="$(p "$CONF_DIR/release.pub")"; fi
  [ -n "$k" ] || k="$RELEASE_PUBKEY_DEFAULT"
  if [ -f "$k" ]; then raw="$(cat "$k")"; else raw="$k"; fi
  case "$raw" in
    *"BEGIN PUBLIC KEY"*) printf '%s\n' "$raw" | openssl pkey -pubin -outform DER -out "$TMP/release-pub.der" 2>/dev/null;;
    *) # 32 raw bytes, base64: the fixed prefix of an Ed25519 SubjectPublicKeyInfo in front of them
       { printf '\060\052\060\005\006\003\053\145\160\003\041\000'; printf '%s' "$raw" | tr -d '[:space:]' | openssl base64 -d -A; } >"$TMP/release-pub.der";;
  esac
  printf '%s' "$TMP/release-pub.der"
}
pubkey_id() { tail -c 32 "$1" | { if command -v sha256 >/dev/null 2>&1; then sha256 -q; else sha256sum | awk '{print $1}'; fi; } | cut -c1-16; }
verify_signature() {   # verify_signature SUMS SIG(base64): fail closed
  _der="$(release_pubkey_file)"
  [ -f "$2" ] || die "$(t m_sig_missing)"
  openssl version >/dev/null 2>&1 || die "$(t m_sig_tool)"
  tr -d '[:space:]' <"$2" | openssl base64 -d -A >"$TMP/sums.sig.bin" 2>/dev/null || die "$(t m_sig_bad)"
  openssl pkeyutl -verify -pubin -inkey "$_der" -keyform DER -rawin -in "$1" -sigfile "$TMP/sums.sig.bin" >/dev/null 2>&1 || die "$(t m_sig_bad)"
  info "$(t m_sig_ok "$(pubkey_id "$_der")")"
}
channel_branch() { if [ "${CHANNEL:-$DEFAULT_CHANNEL}" = dev ]; then echo dev; else echo main; fi; }
release_base() { printf '%s' "${BASE_URL:-$SRC_ROOT/$(channel_branch)}"; }
SRC_ROOT="$SRC_PRIMARY"; flat=""; CH_VERSION=""; CH_BUILD=""
fetch_channel() {   # sets CH_VERSION and CH_BUILD
  SRC_ROOT="$SRC_PRIMARY"
  if ! dl "$(release_base)/channel.json" "$TMP/channel.json"; then
    [ -z "$BASE_URL" ] || die "$(t m_no_release "$(release_base)")"
    SRC_ROOT="$SRC_FALLBACK"
    dl "$(release_base)/channel.json" "$TMP/channel.json" || die "$(t m_no_release "$(release_base)")"
  fi
  flat="$(tr -d '\n' <"$TMP/channel.json")"
  CH_VERSION="$(printf '%s' "$flat" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1 | tr -d '[:space:]')"
  CH_BUILD="$(printf '%s' "$flat" | sed -n 's/.*"build"[[:space:]]*:[[:space:]]*"\([0-9a-f]*\)".*/\1/p' | head -n1)"
  [ -n "$CH_VERSION" ] || die "$(t m_no_release "$(release_base)")"
}
ch_asset_sha() { printf '%s' "$flat" | grep -o '{[^{}]*}' | grep -F '"name"' | grep -F "\"$1\"" | head -n1 | sed -n 's/.*"sha256"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F]*\)".*/\1/p' | tr 'A-F' 'a-f'; }

SRC_DIR=""; RESOLVED_VERSION=""
obtain_release() {   # sets SRC_DIR to the directory that holds bin/ (and agent-dist/)
  if [ -n "$TARBALL" ]; then
    [ -f "$TARBALL" ] || die "$(t m_bad_value --tarball "$TARBALL")"
    tb="$TARBALL"; RESOLVED_VERSION="${WANT_VERSION:-local}"
    warn "--tarball: the archive is not checked against a signature; use it only for a file you verified yourself"
  else
    [ "$DRY" = 0 ] || { say "DRY-RUN: would read channel.json, download toutwaf-freebsd-$ARCHN.tar.gz and verify SHA256SUMS and its signature"; return 0; }
    # ARM64: the archive of a platform holds the data plane, and the data plane of FreeBSD ARM64 is not built (tier 3 target of Rust): no archive exists,
    # said at once instead of a download that fails
    [ "$ARCHN" != arm64 ] || die "$(t m_arm64)"
    fetch_channel
    RESOLVED_VERSION="${WANT_VERSION:-$CH_VERSION}"
    asset="toutwaf-freebsd-$ARCHN.tar.gz"
    rel="$(release_base)/releases/$RESOLVED_VERSION"
    q=""; case "$(release_base)" in http://*|https://*) if [ "$RESOLVED_VERSION" = "$CH_VERSION" ] && [ -n "$CH_BUILD" ]; then q="?b=$CH_BUILD"; fi;; esac
    say "$(t m_fetch "$RESOLVED_VERSION" "$asset")"
    dl "$rel/SHA256SUMS$q" "$TMP/SHA256SUMS" || die "$(t m_no_release "$rel/SHA256SUMS")"
    dl "$rel/SHA256SUMS.sig$q" "$TMP/SHA256SUMS.sig" 2>/dev/null || rm -f "$TMP/SHA256SUMS.sig"
    verify_signature "$TMP/SHA256SUMS" "$TMP/SHA256SUMS.sig"
    want="$(grep " $asset\$" "$TMP/SHA256SUMS" | awk '{print $1}' | tr 'A-F' 'a-f' | head -n1)"
    [ -n "$want" ] || die "$(t m_no_asset "$RESOLVED_VERSION" "$ARCHN")"
    tb="$TMP/$asset"
    dl "$rel/$asset$q" "$tb" || die "$(t m_no_release "$rel/$asset")"
    got="$(sha256_of "$tb")"
    [ "$want" = "$got" ] || die "$(t m_sha_bad)"
    if [ "$RESOLVED_VERSION" = "$CH_VERSION" ]; then
      chsha="$(ch_asset_sha "$asset")"
      [ -z "$chsha" ] || [ "$chsha" = "$got" ] || die "$(t m_sha_bad)"
    fi
    info "$(t m_sha_ok)"
  fi
  mkdir -p "$TMP/x"
  tar -xzf "$tb" -C "$TMP/x" || die "$(t m_bad_value --tarball "$tb")"
  _c="$(find "$TMP/x" -type d -name bin | head -n1)"
  if [ -n "$_c" ]; then SRC_DIR="$(dirname "$_c")"; else SRC_DIR="$TMP/x"; fi
}
same_file() { cmp -s "$1" "$2"; }
install_binary() {   # NAME: atomic, the previous program kept as NAME.prev; 1 when already up to date
  _name="$1"; _src="$SRC_DIR/bin/$_name"; _dst="$(p "$BIN_DIR/$_name")"
  [ -e "$_src" ] || die "$_name missing from the release"
  if [ -x "$_dst" ] && same_file "$_src" "$_dst"; then info "$(t m_uptodate "$_name")"; return 1; fi
  [ ! -x "$_dst" ] || cp -p "$_dst" "$_dst.prev"
  install -m 0755 "$_src" "$_dst.new" && mv -f "$_dst.new" "$_dst" || die "cannot install $_dst"
  info "$(t m_installed "$_dst")"
}
CHANGED_BINS=0
install_release() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: install toutwaf-dp toutwaf-cp toutwafctl into $BIN_DIR (previous ones kept as *.prev), agent-dist into $DATA_DIR/agent-dist"; return 0; fi
  for b in toutwaf-cp toutwaf-dp; do
    case "$COMPONENT:$b" in cp:toutwaf-dp|dp:toutwaf-cp) continue;; esac
    if install_binary "$b"; then CHANGED_BINS=1; fi
  done
  # toutwafctl is toutwaf-cp under another name (the name it is started with picks the program); the installed one is a copy
  if [ "$COMPONENT" != dp ]; then
    if [ ! -x "$(p "$BIN_DIR/toutwafctl")" ] || ! same_file "$SRC_DIR/bin/toutwaf-cp" "$(p "$BIN_DIR/toutwafctl")"; then
      [ ! -x "$(p "$BIN_DIR/toutwafctl")" ] || cp -p "$(p "$BIN_DIR/toutwafctl")" "$(p "$BIN_DIR/toutwafctl.prev")"
      install -m 0755 "$SRC_DIR/bin/toutwaf-cp" "$(p "$BIN_DIR/toutwafctl.new")" && mv -f "$(p "$BIN_DIR/toutwafctl.new")" "$(p "$BIN_DIR/toutwafctl")"
    fi
    if [ -d "$SRC_DIR/agent-dist" ]; then
      mkdir -p "$(p "$DATA_DIR/agent-dist")"
      for f in "$SRC_DIR"/agent-dist/toutwaf-agent-*; do
        if [ -f "$f" ]; then cp -f "$f" "$(p "$DATA_DIR/agent-dist/$(basename "$f")")"; fi
      done
      chown -R "$SVC_USER:$SVC_USER" "$(p "$DATA_DIR/agent-dist")" 2>/dev/null || true
    fi
  fi
  # installer.conf: the channel and the base address this machine updates from, remembered for the console (its update check reads them, the
  # root update helper passes them to the installer). Written only when they were given: a default is not frozen into the file.
  if [ -n "$CHANNEL" ] || [ -n "$BASE_URL" ] || [ "$FEAT_GIVEN" = 1 ]; then
    mkdir -p "$(p "$CONF_DIR")"
    { [ -z "$CHANNEL" ] || printf 'CHANNEL=%s\n' "$CHANNEL"; [ -z "$BASE_URL" ] || printf 'BASE_URL=%s\n' "$BASE_URL"; [ "$FEAT_GIVEN" = 0 ] || printf 'FEATURES=%s\n' "$FEATURES"; } >"$(p "$CONF_DIR/installer.conf")"
    chmod 0644 "$(p "$CONF_DIR/installer.conf")"
  fi
  mkdir -p "$(p /usr/local/bin)"
  for b in toutwafctl toutwaf-cp toutwaf-dp; do
    [ -e "$(p "$BIN_DIR/$b")" ] || continue
    if [ -L "$(p "/usr/local/bin/$b")" ] || [ ! -e "$(p "/usr/local/bin/$b")" ]; then ln -sfn "$BIN_DIR/$b" "$(p "/usr/local/bin/$b")"; fi
  done
  return 0
}

# ---- 4. helpers, rc.d, log rotation, mac_portacl -----------------------------------------------------------------------------------
install_helpers() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: install the root helpers and toutwaf-helperd into $BIN_DIR, the rc.d scripts into /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf"; return 0; fi
  emit_helpers "$TMP/helpers"
  mkdir -p "$(p /usr/local/bin)"
  for f in toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-upgrade toutwaf-helperd; do
    install -m 0755 "$TMP/helpers/$f" "$(p "$BIN_DIR/$f.new")" && mv -f "$(p "$BIN_DIR/$f.new")" "$(p "$BIN_DIR/$f")"
    ln -sfn "$BIN_DIR/$f" "$(p "/usr/local/bin/$f")"
  done
  # the installer itself stays: an update is `toutwaf-install --update`
  # run as toutwaf-install itself (the console's Updates button does): it is already in place, and install(1) refuses to copy a file onto itself (found
  # by running the button on a real FreeBSD: rc 64 after the programs had been replaced)
  if [ -f "$0" ] && [ "$(basename "$0")" != sh ]; then
    if cmp -s "$0" "$(p "$BIN_DIR/toutwaf-install")"; then :
    else install -m 0755 "$0" "$(p "$BIN_DIR/toutwaf-install.new")" && mv -f "$(p "$BIN_DIR/toutwaf-install.new")" "$(p "$BIN_DIR/toutwaf-install")"; fi
  elif dl "$(release_base)/install-freebsd.sh" "$TMP/self.sh" 2>/dev/null; then
    install -m 0755 "$TMP/self.sh" "$(p "$BIN_DIR/toutwaf-install")"
  else
    warn "toutwaf-install could not be kept: download install-freebsd.sh again to update"
  fi
  if [ -f "$(p "$BIN_DIR/toutwaf-install")" ]; then ln -sfn "$BIN_DIR/toutwaf-install" "$(p /usr/local/bin/toutwaf-install)"; fi
  mkdir -p "$(p /usr/local/etc/rc.d)" "$(p /usr/local/etc/newsyslog.conf.d)"
  emit_rc "$TMP/rc"
  for f in toutwaf_cp toutwaf_dp toutwaf_helpers; do install -m 0755 "$TMP/rc/$f" "$(p "/usr/local/etc/rc.d/$f")"; done
  # rotation: /usr/local/etc/newsyslog.conf.d is read by newsyslog(8)
  cat >"$(p /usr/local/etc/newsyslog.conf.d/toutwaf.conf)" <<EOF
# logfilename                          [owner:group]    mode count size when  flags
$LOG_DIR/toutwaf-cp.log                $SVC_USER:$SVC_USER 640  7     10240 *     JC
$LOG_DIR/toutwaf-dp.log                $SVC_USER:$SVC_USER 640  7     10240 *     JC
/var/log/toutwaf-helpers.log                            640  7     10240 *     JC
EOF
  info "$(t m_helpers)"
}
setup_portacl() {   # the data plane is not root: mac_portacl(4) lets the user of the service listen on the ports below 1024
  if [ "$NOPORTACL" = 1 ] || [ "$COMPONENT" = cp ]; then return 0; fi
  rules=""
  uid="$(id -u "$SVC_USER" 2>/dev/null || echo 0)"
  if [ "$uid" = 0 ] && [ "$DRY" = 0 ]; then return 0; fi
  for pt in "$HTTP_PORT" "$HTTPS_PORT"; do
    if [ "$pt" -lt 1024 ]; then rules="$rules${rules:+,}uid:$uid:tcp:$pt"; fi
  done
  if [ "$HTTPS_PORT" -lt 1024 ]; then rules="$rules,uid:$uid:udp:$HTTPS_PORT"; fi
  [ -n "$rules" ] || return 0
  if [ "$DRY" = 1 ]; then say "DRY-RUN: kldload mac_portacl; sysctl.conf block toutwaf-portacl with security.mac.portacl.rules for the data plane"; return 0; fi
  f="$(p /etc/sysctl.conf)"; touch "$f"
  awk '/^# BEGIN toutwaf-portacl/{skip=1} !skip{print} /^# END toutwaf-portacl/{skip=0}' "$f" >"$f.toutwaf.tmp"
  { cat "$f.toutwaf.tmp"; printf '# BEGIN toutwaf-portacl (written by toutwaf-install: the data plane may listen on its ports without being root)\nnet.inet.ip.portrange.reservedlow=0\nnet.inet.ip.portrange.reservedhigh=0\nsecurity.mac.portacl.port_high=1023\nsecurity.mac.portacl.suser_exempt=1\nsecurity.mac.portacl.rules=%s\n# END toutwaf-portacl\n' "$rules"; } >"$f.toutwaf.new"
  rm -f "$f.toutwaf.tmp"; mv -f "$f.toutwaf.new" "$f"
  sysrc kld_list+=mac_portacl >/dev/null 2>&1 || true
  kldstat -q -m mac_portacl 2>/dev/null || kldload mac_portacl 2>/dev/null || warn "mac_portacl could not be loaded: the data plane needs the ports below 1024 (see docs/design/freebsd.md)"
  # applied now, and by /etc/rc.d/sysctl at boot
  sysctl net.inet.ip.portrange.reservedlow=0 net.inet.ip.portrange.reservedhigh=0 security.mac.portacl.port_high=1023 security.mac.portacl.suser_exempt=1 "security.mac.portacl.rules=$rules" >/dev/null 2>&1 || true
}

# ---- 5. pf ---------------------------------------------------------------------------------------------------------------------
PF_TRANS='# BEGIN toutwaf (written by toutwaf-install: the anchors of ToutWAF; translation anchors come before the filter rules)
nat-anchor "toutwaf"
rdr-anchor "toutwaf"
binat-anchor "toutwaf"
nat-anchor "toutwaf_vpn"
# END toutwaf'
PF_FILTER='# BEGIN toutwaf-filter (written by toutwaf-install: the filter anchors of ToutWAF, last)
anchor "toutwaf"
anchor "toutwaf_agent"
# END toutwaf-filter'
pf_merge() {   # pf_merge FILE > stdout: FILE with the managed blocks (an existing copy is replaced, none is duplicated)
  _f="$1"
  if [ ! -s "$_f" ]; then
    printf '# /etc/pf.conf, written by toutwaf-install. Everything the anchors of ToutWAF do not block passes: enabling pf changes nothing until\n# the firewall module of the console loads rules.\nset skip on lo0\n%s\npass all\n%s\n' "$PF_TRANS" "$PF_FILTER"
    return 0
  fi
  PF_TRANS="$PF_TRANS" PF_FILTER="$PF_FILTER" awk '
    /^# BEGIN toutwaf( |$)/ {skip=1}
    /^# BEGIN toutwaf-filter( |$)/ {skip=1}
    skip { if ($0 ~ /^# END toutwaf(-filter)?( |$)/) skip=0; next }
    { lines[++n]=$0 }
    END {
      first=0
      for (i=1;i<=n;i++) if (lines[i] ~ /^[ \t]*(pass|block|match|anchor|antispoof)[ \t]/) { first=i; break }
      for (i=1;i<=n;i++) { if (i==first) print ENVIRON["PF_TRANS"]; print lines[i] }
      if (!first) print ENVIRON["PF_TRANS"]
      print ENVIRON["PF_FILTER"]
    }' "$_f"
}
setup_pf() {
  [ "$NOPF" = 0 ] || return 0
  conf="$(p /etc/pf.conf)"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: add the anchors of ToutWAF to /etc/pf.conf (checked with pfctl -n first, the previous file kept)"; return 0; fi
  [ -f "$conf" ] || touch "$conf"
  pf_merge "$conf" >"$TMP/pf.conf.new"
  if cmp -s "$conf" "$TMP/pf.conf.new"; then info "$(t m_pf_same /etc/pf.conf)"; else
    if [ -z "$ROOT" ]; then
      if ! out="$(pfctl -n -f "$TMP/pf.conf.new" 2>&1)"; then warn "$(t m_pf_bad /etc/pf.conf "$(printf '%s' "$out" | head -n1)")"; return 0; fi
    fi
    bak="$conf.toutwaf-save"; [ -e "$bak" ] || cp -p "$conf" "$bak" 2>/dev/null || true
    cp "$TMP/pf.conf.new" "$conf"
    info "$(t m_pf /etc/pf.conf "$bak")"
    if [ -z "$ROOT" ] && pfctl -s info 2>/dev/null | grep -q 'Status: Enabled'; then pfctl -f /etc/pf.conf >/dev/null 2>&1 || warn "$(t m_pf_bad /etc/pf.conf "pfctl -f")"; fi
  fi
  case ",$FEATURES," in *,firewall,*) sysrc pf_enable=YES >/dev/null 2>&1 || true;; esac
}

# ---- 6. configuration, console account, link of the local data plane -----------------------------------------------------------
v6only() { [ "$(sysctl -n net.inet6.ip6.v6only 2>/dev/null || echo 1)" = 1 ]; }
dp_config() {
  dest="$(p "$CONF_DIR/toutwaf-dp.yaml")"
  [ "$DRY" = 0 ] || return 0
  if v6only; then lh="[\"0.0.0.0:$HTTP_PORT\", \"[::]:$HTTP_PORT\"]"; ls="[\"0.0.0.0:$HTTPS_PORT\", \"[::]:$HTTPS_PORT\"]"; else lh="[\"[::]:$HTTP_PORT\"]"; ls="[\"[::]:$HTTPS_PORT\"]"; fi
  {
    cat <<EOF
# ToutWAF data plane - node configuration (full reference: toutwaf-dp print-config)
group: default
data_dir: $DATA_DIR
certs_dir: $DATA_DIR/certs
listen:
  http: $lh       # FreeBSD answers IPv4 and IPv6 on separate sockets (net.inet6.ip6.v6only=1)
  https: $ls
admin:
  listen: 127.0.0.1:9101          # /healthz /metrics /status /debug/inspect (loopback only)
tls:
  profile: intermediate           # modern = TLS 1.3 only
events:
  spool_dir: $DATA_DIR/spool
logging:
  level: info
  json: true
security:
  no_new_privs: true
EOF
    if [ -n "$CP_URL" ]; then
      echo "control_plane:"; echo "  url: $CP_URL"
      [ -z "$ENROLL_TOKEN" ] || echo "  enroll_token: $ENROLL_TOKEN"
      if [ -n "$CP_CA" ]; then echo "  ca_file: $CONF_DIR/certs/cp-ca.pem"; fi
      echo "  update_hook: [\"$BIN_DIR/toutwaf-upgrade\"]"
    else
      echo "# Standalone mode: serve the applications described in a local policy file (hot reloaded)."
      echo "policy_file: $CONF_DIR/policy.yaml"
    fi
  } | write_if_absent "$dest" 0640 "root:$SVC_USER"
  if [ -n "$CP_CA" ] && [ -n "$CP_URL" ]; then
    mkdir -p "$(p "$CONF_DIR/certs")"
    case "$CP_CA" in http://*|https://*) dl "$CP_CA" "$(p "$CONF_DIR/certs/cp-ca.pem")";; *) [ -f "$CP_CA" ] || die "$(t m_bad_value --cp-ca "$CP_CA")"; cp "$CP_CA" "$(p "$CONF_DIR/certs/cp-ca.pem")";; esac
    chmod 0640 "$(p "$CONF_DIR/certs/cp-ca.pem")"; chown "root:$SVC_USER" "$(p "$CONF_DIR/certs/cp-ca.pem")" 2>/dev/null || true
  fi
  if [ -z "$CP_URL" ] && [ ! -e "$(p "$CONF_DIR/policy.yaml")" ] && [ "$COMPONENT" = dp ]; then
    write_if_absent "$(p "$CONF_DIR/policy.yaml")" 0640 "root:$SVC_USER" <<'EOF'
# Local policy (standalone mode). Edit and save: the data plane reloads it within 2 seconds, no restart.
version: 1
node_group: default
apps:
  - id: example
    name: Example application
    hostnames: [example.com, www.example.com]
    origins:
      - url: http://127.0.0.1:8080
    mode: detect              # detect first, then block once the false positives are reviewed
    settings:
      REDIRECT_HTTP_TO_HTTPS: false
      HSTS: false
EOF
  fi
}
# default_host: how the console is reached when --public-host is not given. The host name is used only when it resolves to an address that is
# not the machine's own loopback (a fresh FreeBSD often has a name that resolves nowhere: the printed link would not open); else the first
# address of the interface of the default route; else any non-loopback IPv4; else the name.
default_host() {
  h="$(hostname -f 2>/dev/null || hostname)"
  if [ -n "$h" ] && a="$(getent hosts "$h" 2>/dev/null | awk 'NR==1{print $1}')" && [ -n "$a" ]; then
    case "$a" in 127.*|::1) ;; *) printf '%s' "$h"; return 0;; esac
  fi
  ifc="$(route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}')"
  ip=""
  [ -z "$ifc" ] || ip="$(ifconfig "$ifc" inet 2>/dev/null | awk '/inet /{print $2; exit}')"
  [ -n "$ip" ] || ip="$(ifconfig -a inet 2>/dev/null | awk '/inet / && $2 !~ /^127\./{print $2; exit}')"
  printf '%s' "${ip:-$h}"
}
cp_config() {
  [ "$DRY" = 0 ] || return 0
  pubhost="${PUBLIC_HOST:-$(default_host)}"
  cat <<EOF | write_if_absent "$(p "$CONF_DIR/toutwaf-cp.yaml")" 0640 "root:$SVC_USER"
# ToutWAF control plane
data_dir: $DATA_DIR
public_url: https://$pubhost:$CP_PORT
listen:
  console: ":$CP_PORT"
  dp: ":9444"
# TLS: without tls.cert / tls.key the control plane generates (and renews) a self-signed certificate in $DATA_DIR/tls.
dataplane:
  inspect_url: http://127.0.0.1:9101/debug/inspect
  http_port: $HTTP_PORT
  https_port: $HTTPS_PORT
EOF
  cat <<EOF | write_if_absent "$(p "$CONF_DIR/cp.env")" 0640 "root:$SVC_USER"
# Extra command-line arguments for toutwaf-cp (read by the rc.d script)
TOUTWAF_CP_ARGS="--config $CONF_DIR/toutwaf-cp.yaml"
EOF
}
BS_PATH=""; BS_USER=""; BS_PASS=""; BS_SETUP=""; JSON=""
bootstrap_console() {
  if [ "$COMPONENT" = dp ] || [ "$DRY" = 1 ]; then return 0; fi
  keep=""; out=""
  cpbin="$(p "$BIN_DIR/toutwaf-cp")"
  if "$cpbin" bootstrap --print-links --no-lookup --json --data "$(p "$DATA_DIR")" --config "$(p "$CONF_DIR/toutwaf-cp.yaml")" 2>>"$TMP/install.log" </dev/null | grep -q '"panel_path"'; then keep="--keep-token"; fi
  # shellcheck disable=SC2086
  if ! out="$("$cpbin" bootstrap --listen-port "$CP_PORT" ${PUBLIC_HOST:+--public-host "$PUBLIC_HOST"} $keep --json --data "$(p "$DATA_DIR")" --config "$(p "$CONF_DIR/toutwaf-cp.yaml")" 2>>"$TMP/install.log" </dev/null)"; then
    warn "$(t m_bootstrap_fail "$TMP/install.log")"; return 0
  fi
  JSON="$out"
  BS_PATH="$(json_str panel_path)"; BS_PATH="${BS_PATH#/}"; BS_PATH="${BS_PATH%/}"
  BS_USER="$(json_str admin_user)"; BS_PASS="$(json_str admin_password)"; BS_SETUP="$(json_str setup_path)"
  JSON=""
  chown -R "$SVC_USER:$SVC_USER" "$(p "$DATA_DIR")" 2>/dev/null || true
}
link_local_dp() {
  if [ "$COMPONENT" != all ] || [ -n "$CP_URL" ] || [ "$DRY" = 1 ]; then return 0; fi
  if ! "$(p "$BIN_DIR/toutwaf-cp")" enroll-local --dp-config "$(p "$CONF_DIR/toutwaf-dp.yaml")" --dp-bin "$(p "$BIN_DIR/toutwaf-dp")" --update-hook "$BIN_DIR/toutwaf-upgrade" \
      --data "$(p "$DATA_DIR")" --dp-data-dir "$(p "$DATA_DIR")" --config "$(p "$CONF_DIR/toutwaf-cp.yaml")" --json >/dev/null 2>>"$TMP/install.log" </dev/null; then
    warn "$(t m_link_fail "$TMP/install.log")"
  fi
  chown -R "$SVC_USER:$SVC_USER" "$(p "$DATA_DIR")" 2>/dev/null || true
}

# ---- 7. services ---------------------------------------------------------------------------------------------------------------
service_list() {
  l="toutwaf_helpers"
  case "$COMPONENT" in all) l="toutwaf_cp toutwaf_dp $l";; cp) l="toutwaf_cp $l";; dp) l="toutwaf_dp $l";; esac
  printf '%s' "$l"
}
start_services() {
  l="$(service_list)"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: sysrc <service>_enable=YES and service <service> restart for: $l"; return 0; fi
  for s in $l; do sysrc "${s}_enable=YES" >/dev/null; done
  sysrc "toutwaf_home=$HOME_DIR" >/dev/null 2>&1 || true
  if [ "$NOSTART" = 1 ]; then say "$(t m_nostart)"; return 0; fi
  for s in $l; do service "$s" restart >/dev/null 2>&1 || service "$s" start || warn "service $s did not start: see $LOG_DIR"; done
  say "$(t m_started "$l")"
}
healthy_once() {   # the services answer: the admin port of the data plane, the state of the control plane
  case "$COMPONENT" in
    all) service toutwaf_cp onestatus >/dev/null 2>&1 && fetch -q -T 5 -o /dev/null "http://127.0.0.1:9101/healthz" 2>/dev/null;;
    dp) fetch -q -T 5 -o /dev/null "http://127.0.0.1:9101/healthz" 2>/dev/null;;
    *) service toutwaf_cp onestatus >/dev/null 2>&1;;
  esac
}
healthy() {   # waits up to TOUTWAF_FBSD_HEALTH_WAIT seconds (60): a machine under emulation or load needs more than the settle time to listen
  _w="${TOUTWAF_FBSD_HEALTH_WAIT:-60}"; _i=0
  while :; do
    healthy_once && return 0
    [ "$_i" -lt "$_w" ] || return 1
    sleep 2; _i=$((_i + 2))
  done
}

# ---- the ToutWAF agent of a WAF node (the same step as install.sh: node_agent_step) -----------------------------------------------------
# A data plane that reports to a console gets the agent of its machine: it is what serves the DNS role when the console gives it to the node.
# The node asks its console for a one-time enrolment token with its own node token (POST /dp/v1/node/agent-enroll), over the connection it
# already verifies, downloads the agent from the console, checks its SHA-256 and runs `toutwaf-agent install`. At an installation and at an
# update; nothing when the agent is there; never fatal. It opens no port, gives no role, agrees to no signed action.
dp_cp_get() {
  awk -v k="$1" '/^control_plane:/{c=1;next} c&&/^[^ \t#]/{c=0} c{line=$0; sub(/[ \t]+#.*$/,"",line); if (match(line,"^[ \t]+" k ":[ \t]*")) {v=substr(line,RSTART+RLENGTH); gsub(/^["\047]|["\047]$/,"",v); print v; exit}}' "$(p "$CONF_DIR/toutwaf-dp.yaml")" 2>/dev/null || true
}
node_agent_install() {   # URL: prints the name the agent was enrolled under (0), or why nothing was installed (1)
  _url="${1%/}"
  for _k in curl sha256 awk; do command -v "$_k" >/dev/null 2>&1 || { printf '%s is not installed (pkg install curl)' "$_k"; return 1; }; done
  _tokf="$(p "$DATA_DIR/node-token")"; _i=0
  while [ ! -s "$_tokf" ] && [ -z "$ROOT" ] && [ "$NOSTART" = 0 ] && [ "$_i" -lt "${TOUTWAF_AGENT_WAIT:-45}" ]; do sleep 1; _i=$((_i + 1)); done
  _tok=""; [ ! -s "$_tokf" ] || _tok="$(sed -n 's/.*"node_token"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$_tokf" | head -n1)"
  [ -n "$_tok" ] || _tok="$(dp_cp_get token)"
  printf '%s' "$_tok" | grep -Eq '^[A-Za-z0-9_.-]{16,200}$' || { printf 'the node has not enrolled with its console yet (no node token in %s)' "$DATA_DIR/node-token"; return 1; }
  _ca="$(dp_cp_get ca_file)"; [ -n "$_ca" ] || { [ ! -r "$(p "$DATA_DIR/cp-ca.pem")" ] || _ca="$DATA_DIR/cp-ca.pem"; }
  _pins="$(awk '/^control_plane:/{c=1;next} c&&/^[^ \t#]/{c=0} c' "$(p "$CONF_DIR/toutwaf-dp.yaml")" 2>/dev/null | grep -o 'sha256//[A-Za-z0-9+/=]*' | paste -sd';' - 2>/dev/null || true)"
  _w="$(mktemp -d)" || { printf 'no temporary directory'; return 1; }
  # the console is verified the way the node verifies it: by the pinned key, else by its certificate (by key when openssl can read it), else by the system store
  : >"$_w/tls"; _agca=""; _agpin=""
  if [ -n "$_pins" ]; then printf 'insecure\npinnedpubkey = "%s"\n' "$_pins" >"$_w/tls"; _agpin="${_pins%%;*}"
  elif [ -n "$_ca" ]; then
    [ -r "$(p "$_ca")" ] || { rm -rf "$_w"; printf 'the certificate of the console (%s) cannot be read' "$_ca"; return 1; }
    _agca="$(p "$_ca")"; printf 'cacert = "%s"\n' "$_agca" >"$_w/tls"
    _k="$(openssl x509 -in "$_agca" -noout -pubkey 2>/dev/null | openssl pkey -pubin -outform DER 2>/dev/null | openssl dgst -sha256 -binary 2>/dev/null | openssl base64 2>/dev/null || true)"
    [ -z "$_k" ] || printf 'insecure\npinnedpubkey = "sha256//%s"\n' "$_k" >"$_w/tls"
  fi
  ( umask 077; printf 'Authorization: Bearer %s\n' "$_tok" >"$_w/h" )
  _code="$(curl -sS -K "$_w/tls" -o "$_w/enrol.json" -w '%{http_code}' --connect-timeout 15 --max-time 60 -X POST -H "@$_w/h" "$_url/dp/v1/node/agent-enroll" 2>"$_w/err")" || _code=000
  case "$_code" in
    200) ;;
    404) rm -rf "$_w"; printf 'the console does not offer it yet (update the console to 0.7.4 or later first)'; return 1;;
    401|403) rm -rf "$_w"; printf 'the console refused the token of this node (HTTP %s)' "$_code"; return 1;;
    409) _k="$(sed -n 's/.*"reason"[[:space:]]*:[[:space:]]*"\([a-z_]*\)".*/\1/p' "$_w/enrol.json" 2>/dev/null | head -n1)"; rm -rf "$_w"
         case "$_k" in agent_build_missing) printf 'the console holds no agent build (its agent-dist folder is empty)';; disabled) printf 'this node is disabled in the console';; *) printf 'the console refused (HTTP 409 %s)' "$_k";; esac; return 1;;
    000) rm -rf "$_w"; printf 'the console %s cannot be reached' "$_url"; return 1;;
    *) rm -rf "$_w"; printf 'the console answered HTTP %s' "$_code"; return 1;;
  esac
  _etok="$(sed -n 's/.*"token"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$_w/enrol.json" | head -n1)"
  _name="$(sed -n 's/.*"name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$_w/enrol.json" | head -n1)"
  _file="toutwaf-agent-freebsd-$ARCHN"
  _want="$(grep -o "\"$_file\"[[:space:]]*:[[:space:]]*\"[0-9a-f]\{64\}\"" "$_w/enrol.json" | grep -o '[0-9a-f]\{64\}' | head -n1 || true)"
  printf '%s' "$_etok" | grep -Eq '^twe_[A-Za-z0-9_-]{16,100}$' || { rm -rf "$_w"; printf 'the console gave an answer this installer does not read (no enrolment token)'; return 1; }
  printf '%s' "$_name" | grep -Eq '^[A-Za-z0-9._ -]{1,80}$' || _name="$(hostname 2>/dev/null || echo node)"
  [ -n "$_want" ] || { rm -rf "$_w"; printf 'the console holds no agent build for this machine (%s)' "$_file"; return 1; }
  ( umask 077; printf 'Authorization: Bearer %s\n' "$_etok" >"$_w/h" )
  curl -fsSL -K "$_w/tls" --retry 2 --connect-timeout 15 --max-time 300 -H "@$_w/h" -o "$_w/toutwaf-agent" "$_url/dp/v1/agent/download/$_file" 2>"$_w/err" || { rm -rf "$_w"; printf 'the agent could not be downloaded from the console'; return 1; }
  _got="$(sha256 -q "$_w/toutwaf-agent")"
  [ "$_got" = "$_want" ] || { rm -rf "$_w"; printf 'the agent downloaded does not match the SHA-256 the console announced: nothing was installed'; return 1; }
  _bin="$(p /usr/local/sbin/toutwaf-agent)"; _had=0; [ ! -e "$_bin" ] || _had=1
  { mkdir -p "$(dirname "$_bin")" && cp "$_w/toutwaf-agent" "$_bin.new" && chmod 0755 "$_bin.new" && mv -f "$_bin.new" "$_bin"; } || { rm -rf "$_w"; rm -f "$_bin.new"; printf 'the agent could not be written to %s' "$_bin"; return 1; }
  set -- install --server "$_url" --token "$_etok" --name "$_name"
  [ -z "$_agca" ] || set -- "$@" --ca "$_agca"
  [ -z "$_agpin" ] || set -- "$@" --pin "$_agpin"
  if ! "$_bin" "$@" >"$_w/out" 2>&1 </dev/null; then
    _k="$(tail -n 3 "$_w/out" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
    [ "$_had" = 1 ] || rm -f "$_bin"
    rm -rf "$_w"; printf 'the agent could not enrol or start (%s)' "${_k:-no output}"; return 1
  fi
  rm -rf "$_w"
  printf 'installed by install-freebsd.sh with the node (name %s)\n' "$_name" >"$(p "$CONF_DIR/agent-by-installer")" 2>/dev/null || true
  printf '%s' "$_name"
}
node_agent_step() {
  [ "$COMPONENT" = dp ] || return 0                     # the machine of the console: the console is a DNS server by itself
  [ "$DRY" = 0 ] || return 0
  [ ! -x "$(p "$BIN_DIR/toutwaf-cp")" ] || return 0
  _u="$(dp_cp_get url)"
  case "$_u" in https://127.0.0.1*|https://localhost*|"https://[::1]"*) return 0;; https://*) ;; *) return 0;; esac
  if [ "$NO_AGENT" = 1 ]; then : >"$(p "$CONF_DIR/no-agent")" 2>/dev/null || true; fi
  if [ "$WITH_AGENT" = 1 ]; then rm -f "$(p "$CONF_DIR/no-agent")"; fi
  if [ -e "$(p "$CONF_DIR/no-agent")" ]; then info "the ToutWAF agent is not installed on this node (--no-agent): it cannot take the DNS role until you run the installer with --update --agent"; return 0; fi
  if [ -x "$(p /usr/local/sbin/toutwaf-agent)" ] && [ -s "$(p /usr/local/etc/toutwaf-agent/agent.json)" ]; then info "the ToutWAF agent is already installed on this machine: left as it is"; return 0; fi
  if [ -n "$ROOT" ] && [ "${TOUTWAF_AGENT_STAGING:-0}" != 1 ]; then return 0; fi   # a tree of the tests is not a machine to enrol
  if _why="$(node_agent_install "$_u")"; then
    say "ToutWAF agent installed and enrolled as '$_why': it opens no port and has no role; the console gives it one (DNS > Servers)"
  else
    warn "the ToutWAF agent was not installed on this node: ${_why:-unknown reason}. The node works as before; run the installer with --update to try again"
  fi
  return 0
}

# ---- run -----------------------------------------------------------------------------------------------------------------------
obtain_release
install_release
install_helpers
setup_portacl
setup_pf
if [ "$ACTION" = install ]; then
  case "$COMPONENT" in all|dp) dp_config;; esac
  case "$COMPONENT" in all|cp) cp_config;; esac
  bootstrap_console
  link_local_dp
fi
if [ "$ACTION" = update ]; then
  start_services
  if [ "$DRY" = 0 ] && [ "$NOSTART" = 0 ] && [ "$CHANGED_BINS" = 1 ]; then
    sleep "${TOUTWAF_FBSD_SETTLE:-3}"
    if ! healthy; then
      # the previous programs are put back, the services restarted: an update never leaves a machine without its proxy
      # atomically (cp over a running program fails with "Text file busy", seen on a real FreeBSD 14.5)
      for b in toutwaf-cp toutwaf-dp toutwafctl; do
        if [ -f "$(p "$BIN_DIR/$b.prev")" ]; then cp -p "$(p "$BIN_DIR/$b.prev")" "$(p "$BIN_DIR/$b.new")" && mv -f "$(p "$BIN_DIR/$b.new")" "$(p "$BIN_DIR/$b")"; fi
      done
      for s in $(service_list); do service "$s" restart >/dev/null 2>&1 || true; done
      die "$(t m_rollback "${RESOLVED_VERSION:-?}")"
    fi
  fi
  if [ "$CHANGED_BINS" = 1 ]; then say "$(t m_update_ok "${RESOLVED_VERSION:-?}")"; else say "$(t m_update_none "${RESOLVED_VERSION:-?}")"; fi
else
  start_services
  if [ "$DRY" = 0 ] && [ "$COMPONENT" != dp ] && [ -n "$BS_PATH" ]; then
    host="${PUBLIC_HOST:-$(default_host)}"
    say "$(t m_panel "https://$host:$CP_PORT/$BS_PATH/")"
    [ -z "$BS_SETUP" ] || say "$(t m_setup_link "https://$host:$CP_PORT/${BS_SETUP#/}")"
    [ -z "$BS_PASS" ] || say "$(t m_admin "$BS_USER" "$BS_PASS")"
  fi
fi
if [ "$ACTION" = install ] || [ "$ACTION" = update ]; then node_agent_step; fi   # the agent of a WAF node (never fatal; --no-agent refuses it)
if [ "$ACTION" = install ] || [ "$ACTION" = update ]; then node_agent_step; fi   # the agent of a WAF node (never fatal; --no-agent refuses it)
say "$(t m_done)"
