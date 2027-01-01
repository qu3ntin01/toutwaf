#!/bin/sh
set -eu

DEFAULT_REPO_BASE="https://repo.qu3ntin.com/include/toutwaf/freebsd/-/raw/main"
REPO_FPR="a29c0e3537d31128da50a6d04e86e6460ead7eec0a0115624004c2a13485cb92"
REPO_NEXT_FPR="30f569a6ae7a5c553667b5b4d90160244f7a936ec9da3576f6b543ae7f658e40"
RELEASE_PUBKEY_DEFAULT='Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs='
RELEASE_PUBKEY_ID='c60cbb7d62ea7c7e'
RELEASE_RECOVERY_PUBKEY='3uB55YtX1XkktP8viEon3Bjc8ZQjtbQzar6D3e3JoQU='
SRC_PRIMARY="${TOUTWAF_SRC_PRIMARY:-https://repo.qu3ntin.com/toutwaf/toutwaf/-/raw}"
SRC_FALLBACK="https://raw.githubusercontent.com/qu3ntin01/toutwaf"
DEFAULT_CHANNEL="stable"
TIMEOUT="${TOUTWAF_FBSD_TIMEOUT:-10}"
ROOT="${TOUTWAF_FBSD_ROOT:-}"
NO_AGENT=0; case "${TOUTWAF_NO_AGENT:-}" in 1|yes|true|on) NO_AGENT=1;; esac; WITH_AGENT=0
FEAT_GIVEN=0; DRY=0; YES=0; MIRROR=1; PKGONLY=0; NOPKG=0; NOSTART=0; NOPORTACL=0; NOPF=0; ACTION=install; PURGE=0
FEATURES="core,firewall,vpn,backup"; REPO_BASE="${TOUTWAF_FBSD_REPO:-$DEFAULT_REPO_BASE}"; EMIT=""; EMIT_HELPERS=""
FORCE=0; CHANNEL=""; WANT_VERSION=""; TARBALL=""; BASE_URL=""; LANG_CODE=""; HOME_DIR="/var/toutwaf"; COMPONENT=all
CP_URL=""; ENROLL_TOKEN=""; CP_CA=""; PUBLIC_HOST=""; CP_PORT=9443; HTTP_PORT=80; HTTPS_PORT=443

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
en|m_oversize|Joining %s from the ToutWAF repository (%s parts, each checked)
en|m_oversize_skip|The large packages of the ToutWAF repository could not be used (%s): they come from the FreeBSD upstream repository
en|m_pkgs|Packages: %s
en|m_pkg_fail|pkg install failed (see above): run again with --no-mirror to use FreeBSD upstream only
en|m_compat_install|The data plane is built for FreeBSD 14 and needs libutil.so.9, which this system does not have: installing %s
en|m_compat_fail|The package %s could not be installed (see above), so the data plane cannot start: libutil.so.9 is missing. Install it with: pkg install %s, then run this installer again
en|m_compat_still|libutil.so.9 is still missing after installing %s: the data plane cannot start
en|m_dg_dry_compat|on FreeBSD 15 and later: pkg install %s when the data plane needs libutil.so.9 and the system does not have it
en|m_pkg_bootstrap|Installing the pkg tool (bootstrap from the FreeBSD repository)
en|m_pkg_bootstrap_fail|The pkg tool is missing and could not be bootstrapped (see above): install it with pkg bootstrap, then run this installer again
en|m_user_dirs|User and directories ready (%s)
en|m_fetch|Downloading ToutWAF %s (%s)
en|m_no_release|Cannot reach the release channel (%s)
en|m_no_asset|ToutWAF %s has no FreeBSD build for %s: see docs/design/freebsd.md
en|m_sha_ok|SHA-256 verified
en|m_sha_bad|SHA-256 of the archive does not match: installation refused
en|m_yanked|Version %s was withdrawn (yanked) and must not be installed. Install the current release, or add --force to override.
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
en|m_archive_ver|The archive is for version %s but the release announced is %s: a mirror replaying an older signed release? Nothing was installed or changed
en|m_downgrade|Version %s is older than the installed %s: use --force to downgrade. Nothing was changed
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
en|m_dg_dry_remove|stop and disable toutwaf_helpers toutwaf_dp toutwaf_cp, remove the rc.d scripts, the pf anchors, the programs and the helpers
en|m_dg_dry_probe|would probe %s/meta.conf (timeout %ss) and enable the ToutWAF repository when it answers
en|m_dg_dry_repo|write %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) and the embedded fingerprint %s
en|m_dg_dry_bootstrap|pkg bootstrap when /usr/local/sbin/pkg is missing
en|m_dg_pkg_upd|the packages could not be updated (see above); the programs are updated all the same
en|m_dg_dry_user|pw groupadd/useradd %s (no login shell, home %s), create %s/{bin,conf,data,logs} and the state directories of the helpers
en|m_dg_tarball_nosig|--tarball: the archive is not checked against a signature; use it only for a file you verified yourself
en|m_dg_dry_download|would read channel.json, download toutwaf-freebsd-%s.tar.gz and verify SHA256SUMS and its signature
en|m_dg_rel_missing|%s missing from the release
en|m_dg_install_fail|cannot install %s
en|m_dg_dry_bins|install toutwaf-dp toutwaf-cp toutwafctl into %s (previous ones kept as *.prev), agent-dist into %s/agent-dist
en|m_dg_dry_helpers|install the root helpers and toutwaf-helperd into %s, the rc.d scripts into /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
en|m_dg_keep_installer|toutwaf-install could not be kept: download install-freebsd.sh again to update
en|m_dg_dry_portacl|kldload mac_portacl; sysctl.conf block toutwaf-portacl with security.mac.portacl.rules for the data plane
en|m_dg_portacl_fail|mac_portacl could not be loaded: the data plane needs the ports below 1024 (see docs/design/freebsd.md)
en|m_dg_dry_pf|add the anchors of ToutWAF to /etc/pf.conf (checked with pfctl -n first, the previous file kept)
en|m_dg_dry_services|sysrc <service>_enable=YES and service <service> restart for: %s
en|m_dg_svc_fail|service %s did not start: see %s
en|m_dg_agent_refused|the ToutWAF agent is not installed on this node (--no-agent): it cannot take the DNS role until you run the installer with --update --agent
en|m_dg_agent_present|the ToutWAF agent is already installed on this machine: left as it is
en|m_dg_agent_enrolled|ToutWAF agent installed and enrolled as '%s': it opens no port and has no role; the console gives it one (DNS > Servers)
en|m_dg_agent_notinstalled|the ToutWAF agent was not installed on this node: %s. The node works as before; run the installer with --update to try again
fr|m_title|Installateur ToutWAF pour FreeBSD
fr|m_not_freebsd|Cet installateur est pour FreeBSD (uname indique %s)
fr|m_root|Exécutez en root (ou utilisez --dry-run)
fr|m_system|Système : FreeBSD ABI %s, fonctions : %s
fr|m_dry|Essai à blanc : rien n'est modifié
fr|m_abi_unmirrored|L'ABI %s n'est pas en miroir (14 et 15, amd64 et aarch64) : dépôt FreeBSD amont seulement
fr|m_mirror_off|Dépôt de paquets ToutWAF désactivé : dépôt FreeBSD amont seulement
fr|m_mirror_down|Le dépôt de paquets ToutWAF ne répond pas (%s) : le dépôt FreeBSD amont est utilisé à la place
fr|m_mirror_ok|Source des paquets : dépôt ToutWAF (signé, empreinte de clé intégrée), dépôt FreeBSD amont en repli
fr|m_oversize|Assemblage de %s depuis le dépôt ToutWAF (%s parties, chacune vérifiée)
fr|m_oversize_skip|Les gros paquets du dépôt ToutWAF n'ont pas pu être utilisés (%s) : ils viennent du dépôt FreeBSD amont
fr|m_pkgs|Paquets : %s
fr|m_pkg_fail|pkg install a échoué (voir plus haut) : relancez avec --no-mirror pour n'utiliser que le dépôt FreeBSD amont
fr|m_compat_install|Le plan de données est compilé pour FreeBSD 14 et a besoin de libutil.so.9, que ce système n'a pas : installation de %s
fr|m_compat_fail|Le paquet %s n'a pas pu être installé (voir plus haut), donc le plan de données ne peut pas démarrer : libutil.so.9 est absente. Installez-le avec : pkg install %s, puis relancez cet installateur
fr|m_compat_still|libutil.so.9 reste absente après l'installation de %s : le plan de données ne peut pas démarrer
fr|m_dg_dry_compat|sur FreeBSD 15 et suivants : pkg install %s quand le plan de données a besoin de libutil.so.9 et que le système ne l'a pas
fr|m_pkg_bootstrap|Installation de l'outil pkg (amorçage depuis le dépôt FreeBSD)
fr|m_pkg_bootstrap_fail|L'outil pkg est absent et n'a pas pu être amorcé (voir plus haut) : installez-le avec pkg bootstrap, puis relancez cet installateur
fr|m_user_dirs|Utilisateur et répertoires prêts (%s)
fr|m_fetch|Téléchargement de ToutWAF %s (%s)
fr|m_no_release|Le canal de publication est inaccessible (%s)
fr|m_no_asset|ToutWAF %s n'a pas de build FreeBSD pour %s : voir docs/design/freebsd.md
fr|m_sha_ok|SHA-256 vérifié
fr|m_sha_bad|Le SHA-256 de l'archive ne correspond pas : installation refusée
fr|m_yanked|La version %s a été retirée (yanked) et ne doit pas être installée. Installez la version courante, ou ajoutez --force pour passer outre.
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
fr|m_archive_ver|L'archive est de la version %s alors que la version annoncée est %s : un miroir qui rejoue une ancienne version signée ? Rien n'a été installé ni modifié
fr|m_downgrade|La version %s est plus ancienne que la version installée %s : utilisez --force pour rétrograder. Rien n'a été modifié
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
fr|m_dg_dry_remove|arrêter et désactiver toutwaf_helpers toutwaf_dp toutwaf_cp, supprimer les scripts rc.d, les ancres pf, les programmes et les assistants
fr|m_dg_dry_probe|sonderait %s/meta.conf (délai %ss) et activerait le dépôt ToutWAF s'il répond
fr|m_dg_dry_repo|écrire %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) et l'empreinte intégrée %s
fr|m_dg_dry_bootstrap|pkg bootstrap si /usr/local/sbin/pkg est absent
fr|m_dg_pkg_upd|les paquets n'ont pas pu être mis à jour (voir ci-dessus) ; les programmes sont mis à jour quand même
fr|m_dg_dry_user|pw groupadd/useradd %s (sans shell de connexion, dossier personnel %s), créer %s/{bin,conf,data,logs} et les répertoires d'état des assistants
fr|m_dg_tarball_nosig|--tarball : l'archive n'est pas vérifiée par une signature ; utilisez-le seulement pour un fichier que vous avez vérifié vous-même
fr|m_dg_dry_download|lirait channel.json, téléchargerait toutwaf-freebsd-%s.tar.gz et vérifierait SHA256SUMS et sa signature
fr|m_dg_rel_missing|%s absent de la version
fr|m_dg_install_fail|impossible d'installer %s
fr|m_dg_dry_bins|installer toutwaf-dp toutwaf-cp toutwafctl dans %s (les précédents gardés en *.prev), agent-dist dans %s/agent-dist
fr|m_dg_dry_helpers|installer les assistants root et toutwaf-helperd dans %s, les scripts rc.d dans /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
fr|m_dg_keep_installer|toutwaf-install n'a pas pu être conservé : retéléchargez install-freebsd.sh pour mettre à jour
fr|m_dg_dry_portacl|kldload mac_portacl ; bloc toutwaf-portacl de sysctl.conf avec security.mac.portacl.rules pour le plan de données
fr|m_dg_portacl_fail|mac_portacl n'a pas pu être chargé : le plan de données a besoin des ports inférieurs à 1024 (voir docs/design/freebsd.md)
fr|m_dg_dry_pf|ajouter les ancres de ToutWAF à /etc/pf.conf (vérifié d'abord avec pfctl -n, l'ancien fichier conservé)
fr|m_dg_dry_services|sysrc <service>_enable=YES et service <service> restart pour : %s
fr|m_dg_svc_fail|le service %s n'a pas démarré : voir %s
fr|m_dg_agent_refused|l'agent ToutWAF n'est pas installé sur ce nœud (--no-agent) : il ne peut pas prendre le rôle DNS tant que vous n'exécutez pas l'installateur avec --update --agent
fr|m_dg_agent_present|l'agent ToutWAF est déjà installé sur cette machine : laissé tel quel
fr|m_dg_agent_enrolled|agent ToutWAF installé et inscrit sous '%s' : il n'ouvre aucun port et n'a aucun rôle ; la console lui en donne un (DNS > Serveurs)
fr|m_dg_agent_notinstalled|l'agent ToutWAF n'a pas été installé sur ce nœud : %s. Le nœud fonctionne comme avant ; exécutez l'installateur avec --update pour réessayer
es|m_title|Instalador de ToutWAF para FreeBSD
es|m_not_freebsd|Este instalador es para FreeBSD (uname dice %s)
es|m_root|Ejecute como root (o use --dry-run)
es|m_system|Sistema: FreeBSD ABI %s, funciones: %s
es|m_dry|Simulación: no se cambia nada
es|m_abi_unmirrored|La ABI %s no está en el espejo (14 y 15, amd64 y aarch64): solo el repositorio de FreeBSD
es|m_mirror_off|Repositorio de paquetes de ToutWAF desactivado: solo el de FreeBSD
es|m_mirror_down|El repositorio de paquetes de ToutWAF no responde (%s): se usa el de FreeBSD
es|m_mirror_ok|Origen de paquetes: repositorio de ToutWAF (firmado, huella de clave integrada) y el de FreeBSD como respaldo
es|m_oversize|Uniendo %s desde el repositorio de ToutWAF (%s partes, cada una verificada)
es|m_oversize_skip|No se pudieron usar los paquetes grandes del repositorio de ToutWAF (%s): se toman del repositorio de FreeBSD
es|m_pkgs|Paquetes: %s
es|m_pkg_fail|pkg install falló (vea arriba): vuelva a ejecutar con --no-mirror para usar solo FreeBSD
es|m_compat_install|El plano de datos está compilado para FreeBSD 14 y necesita libutil.so.9, que este sistema no tiene: instalando %s
es|m_compat_fail|No se pudo instalar el paquete %s (vea arriba), así que el plano de datos no puede arrancar: falta libutil.so.9. Instálelo con: pkg install %s y vuelva a ejecutar este instalador
es|m_compat_still|libutil.so.9 sigue sin estar tras instalar %s: el plano de datos no puede arrancar
es|m_dg_dry_compat|en FreeBSD 15 y posteriores: pkg install %s cuando el plano de datos necesita libutil.so.9 y el sistema no la tiene
es|m_pkg_bootstrap|Instalando la herramienta pkg (arranque desde el repositorio de FreeBSD)
es|m_pkg_bootstrap_fail|Falta la herramienta pkg y no se pudo arrancar (vea arriba): instálela con pkg bootstrap y vuelva a ejecutar este instalador
es|m_user_dirs|Usuario y directorios listos (%s)
es|m_fetch|Descargando ToutWAF %s (%s)
es|m_no_release|No se puede acceder al canal de versiones (%s)
es|m_no_asset|ToutWAF %s no tiene compilación de FreeBSD para %s: vea docs/design/freebsd.md
es|m_sha_ok|SHA-256 verificado
es|m_sha_bad|El SHA-256 del archivo no coincide: instalación rechazada
es|m_yanked|La versión %s fue retirada (yanked) y no debe instalarse. Instale la versión actual o añada --force para ignorarlo.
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
es|m_archive_ver|El archivo es de la versión %s pero la versión anunciada es %s: ¿un espejo que reproduce una versión firmada antigua? No se ha instalado ni modificado nada
es|m_downgrade|La versión %s es anterior a la instalada %s: use --force para degradar. No se ha modificado nada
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
es|m_dg_dry_remove|detener y desactivar toutwaf_helpers toutwaf_dp toutwaf_cp, eliminar los scripts rc.d, los anclajes pf, los programas y los asistentes
es|m_dg_dry_probe|sondearía %s/meta.conf (tiempo de espera %ss) y activaría el repositorio de ToutWAF si responde
es|m_dg_dry_repo|escribir %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) y la huella integrada %s
es|m_dg_dry_bootstrap|pkg bootstrap si falta /usr/local/sbin/pkg
es|m_dg_pkg_upd|no se han podido actualizar los paquetes (véase arriba); los programas se actualizan de todos modos
es|m_dg_dry_user|pw groupadd/useradd %s (sin shell de inicio, directorio personal %s), crear %s/{bin,conf,data,logs} y los directorios de estado de los asistentes
es|m_dg_tarball_nosig|--tarball: el archivo no se comprueba con una firma; úselo solo con un archivo que haya verificado usted mismo
es|m_dg_dry_download|leería channel.json, descargaría toutwaf-freebsd-%s.tar.gz y verificaría SHA256SUMS y su firma
es|m_dg_rel_missing|%s no está en la versión
es|m_dg_install_fail|no se puede instalar %s
es|m_dg_dry_bins|instalar toutwaf-dp toutwaf-cp toutwafctl en %s (los anteriores se guardan como *.prev), agent-dist en %s/agent-dist
es|m_dg_dry_helpers|instalar los asistentes de root y toutwaf-helperd en %s, los scripts rc.d en /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
es|m_dg_keep_installer|no se ha podido conservar toutwaf-install: vuelva a descargar install-freebsd.sh para actualizar
es|m_dg_dry_portacl|kldload mac_portacl; bloque toutwaf-portacl de sysctl.conf con security.mac.portacl.rules para el plano de datos
es|m_dg_portacl_fail|no se ha podido cargar mac_portacl: el plano de datos necesita los puertos inferiores a 1024 (véase docs/design/freebsd.md)
es|m_dg_dry_pf|añadir los anclajes de ToutWAF a /etc/pf.conf (comprobado antes con pfctl -n, se conserva el archivo anterior)
es|m_dg_dry_services|sysrc <service>_enable=YES y service <service> restart para: %s
es|m_dg_svc_fail|el servicio %s no ha arrancado: véase %s
es|m_dg_agent_refused|el agente ToutWAF no está instalado en este nodo (--no-agent): no puede asumir el rol DNS hasta que ejecute el instalador con --update --agent
es|m_dg_agent_present|el agente ToutWAF ya está instalado en esta máquina: se deja tal cual
es|m_dg_agent_enrolled|agente ToutWAF instalado e inscrito como '%s': no abre ningún puerto ni tiene rol; la consola le asigna uno (DNS > Servidores)
es|m_dg_agent_notinstalled|no se ha instalado el agente ToutWAF en este nodo: %s. El nodo funciona como antes; ejecute el instalador con --update para volver a intentarlo
de|m_title|ToutWAF-Installer für FreeBSD
de|m_not_freebsd|Dieser Installer ist für FreeBSD (uname meldet %s)
de|m_root|Als root ausführen (oder --dry-run verwenden)
de|m_system|System: FreeBSD-ABI %s, Funktionen: %s
de|m_dry|Testlauf: nichts wird geändert
de|m_abi_unmirrored|Die ABI %s wird nicht gespiegelt (14 und 15, amd64 und aarch64): nur das FreeBSD-Upstream-Repository
de|m_mirror_off|ToutWAF-Paketquelle deaktiviert: nur FreeBSD-Upstream
de|m_mirror_down|Die ToutWAF-Paketquelle antwortet nicht (%s): stattdessen wird das FreeBSD-Upstream-Repository verwendet
de|m_mirror_ok|Paketquelle: ToutWAF-Repository (signiert, Schlüssel-Fingerabdruck eingebettet), FreeBSD-Upstream als Rückfall
de|m_oversize|%s wird aus der ToutWAF-Paketquelle zusammengesetzt (%s Teile, jeder geprüft)
de|m_oversize_skip|Die großen Pakete der ToutWAF-Paketquelle konnten nicht verwendet werden (%s): sie kommen aus dem FreeBSD-Upstream-Repository
de|m_pkgs|Pakete: %s
de|m_pkg_fail|pkg install ist fehlgeschlagen (siehe oben): mit --no-mirror erneut starten, um nur FreeBSD-Upstream zu verwenden
de|m_compat_install|Die Datenebene ist für FreeBSD 14 gebaut und braucht libutil.so.9, die dieses System nicht hat: %s wird installiert
de|m_compat_fail|Das Paket %s konnte nicht installiert werden (siehe oben), daher kann die Datenebene nicht starten: libutil.so.9 fehlt. Installieren Sie es mit: pkg install %s und starten Sie diesen Installer erneut
de|m_compat_still|libutil.so.9 fehlt nach der Installation von %s weiterhin: die Datenebene kann nicht starten
de|m_dg_dry_compat|ab FreeBSD 15: pkg install %s, wenn die Datenebene libutil.so.9 braucht und das System sie nicht hat
de|m_pkg_bootstrap|pkg wird installiert (Bootstrap aus dem FreeBSD-Repository)
de|m_pkg_bootstrap_fail|pkg fehlt und konnte nicht installiert werden (siehe oben): mit pkg bootstrap installieren und diesen Installer erneut starten
de|m_user_dirs|Benutzer und Verzeichnisse bereit (%s)
de|m_fetch|ToutWAF %s (%s) wird heruntergeladen
de|m_no_release|Der Release-Kanal ist nicht erreichbar (%s)
de|m_no_asset|ToutWAF %s hat kein FreeBSD-Build für %s: siehe docs/design/freebsd.md
de|m_sha_ok|SHA-256 geprüft
de|m_sha_bad|Das SHA-256 des Archivs stimmt nicht überein: Installation abgelehnt
de|m_yanked|Version %s wurde zurückgezogen (yanked) und darf nicht installiert werden. Die aktuelle Version installieren oder --force zum Übergehen angeben.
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
de|m_archive_ver|Das Archiv ist Version %s, angekündigt ist aber %s: spielt ein Spiegel eine ältere signierte Version ab? Nichts wurde installiert oder geändert
de|m_downgrade|Die Version %s ist älter als die installierte %s: --force zum Downgrade. Nichts wurde geändert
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
de|m_dg_dry_remove|toutwaf_helpers toutwaf_dp toutwaf_cp stoppen und deaktivieren, die rc.d-Skripte, die pf-Anker, die Programme und die Hilfsprogramme entfernen
de|m_dg_dry_probe|würde %s/meta.conf abfragen (Zeitlimit %ss) und das ToutWAF-Repository aktivieren, wenn es antwortet
de|m_dg_dry_repo|%s/repos/toutwaf.conf schreiben (url %s, signature_type fingerprints, priority 10) und den eingebetteten Fingerabdruck %s
de|m_dg_dry_bootstrap|pkg bootstrap, wenn /usr/local/sbin/pkg fehlt
de|m_dg_pkg_upd|die Pakete konnten nicht aktualisiert werden (siehe oben); die Programme werden trotzdem aktualisiert
de|m_dg_dry_user|pw groupadd/useradd %s (keine Login-Shell, Home %s), %s/{bin,conf,data,logs} und die Statusverzeichnisse der Hilfsprogramme anlegen
de|m_dg_tarball_nosig|--tarball: das Archiv wird nicht gegen eine Signatur geprüft; nur für eine selbst geprüfte Datei verwenden
de|m_dg_dry_download|würde channel.json lesen, toutwaf-freebsd-%s.tar.gz herunterladen und SHA256SUMS samt Signatur prüfen
de|m_dg_rel_missing|%s fehlt in der Version
de|m_dg_install_fail|%s kann nicht installiert werden
de|m_dg_dry_bins|toutwaf-dp toutwaf-cp toutwafctl nach %s installieren (die vorherigen als *.prev behalten), agent-dist nach %s/agent-dist
de|m_dg_dry_helpers|die root-Hilfsprogramme und toutwaf-helperd nach %s installieren, die rc.d-Skripte nach /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
de|m_dg_keep_installer|toutwaf-install konnte nicht behalten werden: install-freebsd.sh zum Aktualisieren erneut herunterladen
de|m_dg_dry_portacl|kldload mac_portacl; sysctl.conf-Block toutwaf-portacl mit security.mac.portacl.rules für die Datenebene
de|m_dg_portacl_fail|mac_portacl konnte nicht geladen werden: die Datenebene braucht die Ports unter 1024 (siehe docs/design/freebsd.md)
de|m_dg_dry_pf|die Anker von ToutWAF zu /etc/pf.conf hinzufügen (zuerst mit pfctl -n geprüft, die vorherige Datei bleibt erhalten)
de|m_dg_dry_services|sysrc <service>_enable=YES und service <service> restart für: %s
de|m_dg_svc_fail|Dienst %s wurde nicht gestartet: siehe %s
de|m_dg_agent_refused|der ToutWAF-Agent ist auf diesem Knoten nicht installiert (--no-agent): er kann die DNS-Rolle erst übernehmen, wenn Sie das Installationsprogramm mit --update --agent ausführen
de|m_dg_agent_present|der ToutWAF-Agent ist auf dieser Maschine bereits installiert: bleibt unverändert
de|m_dg_agent_enrolled|ToutWAF-Agent installiert und als '%s' angemeldet: er öffnet keinen Port und hat keine Rolle; die Konsole gibt ihm eine (DNS > Server)
de|m_dg_agent_notinstalled|der ToutWAF-Agent wurde auf diesem Knoten nicht installiert: %s. Der Knoten funktioniert wie bisher; führen Sie das Installationsprogramm mit --update aus, um es erneut zu versuchen
it|m_title|Installer di ToutWAF per FreeBSD
it|m_not_freebsd|Questo installer è per FreeBSD (uname indica %s)
it|m_root|Eseguire come root (oppure usare --dry-run)
it|m_system|Sistema: FreeBSD ABI %s, funzioni: %s
it|m_dry|Prova a vuoto: nulla viene modificato
it|m_abi_unmirrored|L'ABI %s non è nel mirror (14 e 15, amd64 e aarch64): solo il repository FreeBSD
it|m_mirror_off|Repository di pacchetti ToutWAF disattivato: solo quello di FreeBSD
it|m_mirror_down|Il repository di pacchetti ToutWAF non risponde (%s): si usa quello di FreeBSD
it|m_mirror_ok|Origine dei pacchetti: repository ToutWAF (firmato, impronta della chiave incorporata), FreeBSD come ripiego
it|m_oversize|Assemblaggio di %s dal repository ToutWAF (%s parti, ognuna verificata)
it|m_oversize_skip|Non è stato possibile usare i pacchetti grandi del repository ToutWAF (%s): vengono presi dal repository FreeBSD
it|m_pkgs|Pacchetti: %s
it|m_pkg_fail|pkg install non è riuscito (vedi sopra): rilanciare con --no-mirror per usare solo FreeBSD
it|m_compat_install|Il piano dati è compilato per FreeBSD 14 e richiede libutil.so.9, che questo sistema non ha: installazione di %s
it|m_compat_fail|Il pacchetto %s non è stato installato (vedi sopra), quindi il piano dati non può partire: manca libutil.so.9. Installarlo con: pkg install %s e rilanciare questo installer
it|m_compat_still|libutil.so.9 manca ancora dopo l'installazione di %s: il piano dati non può partire
it|m_dg_dry_compat|su FreeBSD 15 e successivi: pkg install %s quando il piano dati richiede libutil.so.9 e il sistema non ce l'ha
it|m_pkg_bootstrap|Installazione dello strumento pkg (bootstrap dal repository FreeBSD)
it|m_pkg_bootstrap_fail|Lo strumento pkg manca e non è stato possibile installarlo (vedi sopra): installarlo con pkg bootstrap e rilanciare questo installer
it|m_user_dirs|Utente e directory pronti (%s)
it|m_fetch|Download di ToutWAF %s (%s)
it|m_no_release|Canale di rilascio non raggiungibile (%s)
it|m_no_asset|ToutWAF %s non ha una build FreeBSD per %s: vedi docs/design/freebsd.md
it|m_sha_ok|SHA-256 verificato
it|m_sha_bad|Lo SHA-256 dell'archivio non corrisponde: installazione rifiutata
it|m_yanked|La versione %s è stata ritirata (yanked) e non va installata. Installi la versione corrente o aggiunga --force per forzare.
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
it|m_archive_ver|L'archivio è della versione %s ma la versione annunciata è %s: un mirror che ripropone una vecchia versione firmata? Nulla è stato installato o modificato
it|m_downgrade|La versione %s è più vecchia di quella installata %s: usare --force per il downgrade. Nulla è stato modificato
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
it|m_dg_dry_remove|arrestare e disattivare toutwaf_helpers toutwaf_dp toutwaf_cp, rimuovere gli script rc.d, gli anchor pf, i programmi e gli assistenti
it|m_dg_dry_probe|interrogherebbe %s/meta.conf (timeout %ss) e attiverebbe il repository ToutWAF se risponde
it|m_dg_dry_repo|scrivere %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) e l'impronta integrata %s
it|m_dg_dry_bootstrap|pkg bootstrap se /usr/local/sbin/pkg manca
it|m_dg_pkg_upd|impossibile aggiornare i pacchetti (vedere sopra); i programmi vengono aggiornati comunque
it|m_dg_dry_user|pw groupadd/useradd %s (nessuna shell di login, home %s), creare %s/{bin,conf,data,logs} e le directory di stato degli assistenti
it|m_dg_tarball_nosig|--tarball: l'archivio non viene verificato con una firma; usarlo solo per un file verificato di persona
it|m_dg_dry_download|leggerebbe channel.json, scaricherebbe toutwaf-freebsd-%s.tar.gz e verificherebbe SHA256SUMS e la sua firma
it|m_dg_rel_missing|%s mancante nel rilascio
it|m_dg_install_fail|impossibile installare %s
it|m_dg_dry_bins|installare toutwaf-dp toutwaf-cp toutwafctl in %s (i precedenti conservati come *.prev), agent-dist in %s/agent-dist
it|m_dg_dry_helpers|installare gli assistenti root e toutwaf-helperd in %s, gli script rc.d in /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
it|m_dg_keep_installer|impossibile conservare toutwaf-install: scaricare di nuovo install-freebsd.sh per aggiornare
it|m_dg_dry_portacl|kldload mac_portacl; blocco toutwaf-portacl di sysctl.conf con security.mac.portacl.rules per il piano dati
it|m_dg_portacl_fail|impossibile caricare mac_portacl: il piano dati ha bisogno delle porte sotto 1024 (vedere docs/design/freebsd.md)
it|m_dg_dry_pf|aggiungere gli anchor di ToutWAF a /etc/pf.conf (verificato prima con pfctl -n, il file precedente conservato)
it|m_dg_dry_services|sysrc <service>_enable=YES e service <service> restart per: %s
it|m_dg_svc_fail|il servizio %s non si è avviato: vedere %s
it|m_dg_agent_refused|l'agente ToutWAF non è installato su questo nodo (--no-agent): non può assumere il ruolo DNS finché non si esegue il programma di installazione con --update --agent
it|m_dg_agent_present|l'agente ToutWAF è già installato su questa macchina: lasciato com'è
it|m_dg_agent_enrolled|agente ToutWAF installato e registrato come '%s': non apre alcuna porta e non ha alcun ruolo; la console gliene assegna uno (DNS > Server)
it|m_dg_agent_notinstalled|l'agente ToutWAF non è stato installato su questo nodo: %s. Il nodo funziona come prima; eseguire il programma di installazione con --update per riprovare
pt|m_title|Instalador do ToutWAF para FreeBSD
pt|m_not_freebsd|Este instalador é para FreeBSD (o uname indica %s)
pt|m_root|Execute como root (ou use --dry-run)
pt|m_system|Sistema: FreeBSD ABI %s, funcionalidades: %s
pt|m_dry|Simulação: nada é alterado
pt|m_abi_unmirrored|A ABI %s não está no espelho (14 e 15, amd64 e aarch64): apenas o repositório FreeBSD
pt|m_mirror_off|Repositório de pacotes do ToutWAF desativado: apenas o do FreeBSD
pt|m_mirror_down|O repositório de pacotes do ToutWAF não responde (%s): usa-se o do FreeBSD
pt|m_mirror_ok|Origem dos pacotes: repositório do ToutWAF (assinado, impressão digital da chave incorporada), FreeBSD como alternativa
pt|m_oversize|A juntar %s a partir do repositório do ToutWAF (%s partes, cada uma verificada)
pt|m_oversize_skip|Não foi possível usar os pacotes grandes do repositório do ToutWAF (%s): vêm do repositório do FreeBSD
pt|m_pkgs|Pacotes: %s
pt|m_pkg_fail|pkg install falhou (veja acima): execute de novo com --no-mirror para usar só o FreeBSD
pt|m_compat_install|O plano de dados é compilado para FreeBSD 14 e precisa de libutil.so.9, que este sistema não tem: a instalar %s
pt|m_compat_fail|Não foi possível instalar o pacote %s (veja acima), por isso o plano de dados não consegue arrancar: falta libutil.so.9. Instale-o com: pkg install %s e execute este instalador de novo
pt|m_compat_still|libutil.so.9 continua em falta depois de instalar %s: o plano de dados não consegue arrancar
pt|m_dg_dry_compat|no FreeBSD 15 e posteriores: pkg install %s quando o plano de dados precisa de libutil.so.9 e o sistema não a tem
pt|m_pkg_bootstrap|Instalando a ferramenta pkg (bootstrap a partir do repositório do FreeBSD)
pt|m_pkg_bootstrap_fail|A ferramenta pkg não existe e não foi possível instalá-la (veja acima): instale-a com pkg bootstrap e execute este instalador de novo
pt|m_user_dirs|Utilizador e diretórios prontos (%s)
pt|m_fetch|A transferir o ToutWAF %s (%s)
pt|m_no_release|Não é possível aceder ao canal de versões (%s)
pt|m_no_asset|O ToutWAF %s não tem compilação FreeBSD para %s: veja docs/design/freebsd.md
pt|m_sha_ok|SHA-256 verificado
pt|m_sha_bad|O SHA-256 do arquivo não corresponde: instalação recusada
pt|m_yanked|A versão %s foi retirada (yanked) e não deve ser instalada. Instale a versão atual ou acrescente --force para ignorar.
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
pt|m_archive_ver|O arquivo é da versão %s mas a versão anunciada é %s: um espelho a repetir uma versão assinada antiga? Nada foi instalado nem alterado
pt|m_downgrade|A versão %s é mais antiga do que a instalada %s: use --force para reverter. Nada foi alterado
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
pt|m_dg_dry_remove|parar e desativar toutwaf_helpers toutwaf_dp toutwaf_cp, remover os scripts rc.d, as âncoras pf, os programas e os assistentes
pt|m_dg_dry_probe|sondaria %s/meta.conf (tempo limite %ss) e ativaria o repositório ToutWAF se responder
pt|m_dg_dry_repo|escrever %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) e a impressão digital integrada %s
pt|m_dg_dry_bootstrap|pkg bootstrap se /usr/local/sbin/pkg estiver em falta
pt|m_dg_pkg_upd|não foi possível atualizar os pacotes (ver acima); os programas são atualizados mesmo assim
pt|m_dg_dry_user|pw groupadd/useradd %s (sem shell de início de sessão, pasta pessoal %s), criar %s/{bin,conf,data,logs} e os diretórios de estado dos assistentes
pt|m_dg_tarball_nosig|--tarball: o arquivo não é verificado com uma assinatura; use-o apenas para um ficheiro que verificou por si
pt|m_dg_dry_download|leria channel.json, transferiria toutwaf-freebsd-%s.tar.gz e verificaria o SHA256SUMS e a sua assinatura
pt|m_dg_rel_missing|%s em falta na versão
pt|m_dg_install_fail|não é possível instalar %s
pt|m_dg_dry_bins|instalar toutwaf-dp toutwaf-cp toutwafctl em %s (os anteriores guardados como *.prev), agent-dist em %s/agent-dist
pt|m_dg_dry_helpers|instalar os assistentes de root e o toutwaf-helperd em %s, os scripts rc.d em /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
pt|m_dg_keep_installer|não foi possível guardar o toutwaf-install: transfira de novo o install-freebsd.sh para atualizar
pt|m_dg_dry_portacl|kldload mac_portacl; bloco toutwaf-portacl do sysctl.conf com security.mac.portacl.rules para o plano de dados
pt|m_dg_portacl_fail|não foi possível carregar o mac_portacl: o plano de dados precisa das portas abaixo de 1024 (ver docs/design/freebsd.md)
pt|m_dg_dry_pf|adicionar as âncoras do ToutWAF a /etc/pf.conf (verificado primeiro com pfctl -n, o ficheiro anterior mantido)
pt|m_dg_dry_services|sysrc <service>_enable=YES e service <service> restart para: %s
pt|m_dg_svc_fail|o serviço %s não arrancou: ver %s
pt|m_dg_agent_refused|o agente ToutWAF não está instalado neste nó (--no-agent): não pode assumir a função DNS até executar o instalador com --update --agent
pt|m_dg_agent_present|o agente ToutWAF já está instalado nesta máquina: deixado como está
pt|m_dg_agent_enrolled|agente ToutWAF instalado e inscrito como '%s': não abre nenhuma porta e não tem função; a consola atribui-lhe uma (DNS > Servidores)
pt|m_dg_agent_notinstalled|o agente ToutWAF não foi instalado neste nó: %s. O nó funciona como antes; execute o instalador com --update para tentar de novo
nl|m_title|ToutWAF-installatieprogramma voor FreeBSD
nl|m_not_freebsd|Dit installatieprogramma is voor FreeBSD (uname meldt %s)
nl|m_root|Voer uit als root (of gebruik --dry-run)
nl|m_system|Systeem: FreeBSD-ABI %s, functies: %s
nl|m_dry|Proefrun: er wordt niets gewijzigd
nl|m_abi_unmirrored|ABI %s wordt niet gespiegeld (14 en 15, amd64 en aarch64): alleen de FreeBSD-upstreamrepository
nl|m_mirror_off|ToutWAF-pakketrepository uitgeschakeld: alleen FreeBSD-upstream
nl|m_mirror_down|De ToutWAF-pakketrepository antwoordt niet (%s): de FreeBSD-upstreamrepository wordt gebruikt
nl|m_mirror_ok|Pakketbron: ToutWAF-repository (ondertekend, sleutelvingerafdruk ingebouwd), FreeBSD-upstream als terugval
nl|m_oversize|%s wordt samengevoegd uit de ToutWAF-repository (%s delen, elk gecontroleerd)
nl|m_oversize_skip|De grote pakketten van de ToutWAF-repository konden niet worden gebruikt (%s): ze komen uit de FreeBSD-upstreamrepository
nl|m_pkgs|Pakketten: %s
nl|m_pkg_fail|pkg install is mislukt (zie boven): start opnieuw met --no-mirror om alleen FreeBSD-upstream te gebruiken
nl|m_compat_install|Het dataplane is gebouwd voor FreeBSD 14 en heeft libutil.so.9 nodig, die dit systeem niet heeft: %s wordt geïnstalleerd
nl|m_compat_fail|Het pakket %s kon niet worden geïnstalleerd (zie boven), dus het dataplane kan niet starten: libutil.so.9 ontbreekt. Installeer het met: pkg install %s en start dit installatieprogramma opnieuw
nl|m_compat_still|libutil.so.9 ontbreekt nog steeds na de installatie van %s: het dataplane kan niet starten
nl|m_dg_dry_compat|op FreeBSD 15 en later: pkg install %s wanneer het dataplane libutil.so.9 nodig heeft en het systeem die niet heeft
nl|m_pkg_bootstrap|pkg wordt geïnstalleerd (bootstrap vanuit de FreeBSD-repository)
nl|m_pkg_bootstrap_fail|pkg ontbreekt en kon niet worden geïnstalleerd (zie boven): installeer het met pkg bootstrap en start dit installatieprogramma opnieuw
nl|m_user_dirs|Gebruiker en mappen gereed (%s)
nl|m_fetch|ToutWAF %s (%s) downloaden
nl|m_no_release|Het releasekanaal is niet bereikbaar (%s)
nl|m_no_asset|ToutWAF %s heeft geen FreeBSD-build voor %s: zie docs/design/freebsd.md
nl|m_sha_ok|SHA-256 gecontroleerd
nl|m_sha_bad|De SHA-256 van het archief komt niet overeen: installatie geweigerd
nl|m_yanked|Versie %s is ingetrokken (yanked) en mag niet worden geïnstalleerd. Installeer de huidige versie of voeg --force toe om te negeren.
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
nl|m_archive_ver|Het archief is versie %s maar de aangekondigde versie is %s: een mirror die een oudere ondertekende versie herhaalt? Er is niets geïnstalleerd of gewijzigd
nl|m_downgrade|Versie %s is ouder dan de geïnstalleerde %s: gebruik --force om terug te gaan. Er is niets gewijzigd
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
nl|m_dg_dry_remove|toutwaf_helpers toutwaf_dp toutwaf_cp stoppen en uitschakelen, de rc.d-scripts, de pf-ankers, de programma's en de hulpprogramma's verwijderen
nl|m_dg_dry_probe|zou %s/meta.conf bevragen (time-out %ss) en de ToutWAF-repository inschakelen als die antwoordt
nl|m_dg_dry_repo|%s/repos/toutwaf.conf schrijven (url %s, signature_type fingerprints, priority 10) en de ingebouwde vingerafdruk %s
nl|m_dg_dry_bootstrap|pkg bootstrap als /usr/local/sbin/pkg ontbreekt
nl|m_dg_pkg_upd|de pakketten konden niet worden bijgewerkt (zie hierboven); de programma's worden toch bijgewerkt
nl|m_dg_dry_user|pw groupadd/useradd %s (geen login-shell, thuismap %s), %s/{bin,conf,data,logs} en de statusmappen van de hulpprogramma's aanmaken
nl|m_dg_tarball_nosig|--tarball: het archief wordt niet tegen een handtekening gecontroleerd; gebruik het alleen voor een bestand dat u zelf hebt gecontroleerd
nl|m_dg_dry_download|zou channel.json lezen, toutwaf-freebsd-%s.tar.gz downloaden en SHA256SUMS en de handtekening ervan controleren
nl|m_dg_rel_missing|%s ontbreekt in de release
nl|m_dg_install_fail|%s kan niet worden geïnstalleerd
nl|m_dg_dry_bins|toutwaf-dp toutwaf-cp toutwafctl installeren in %s (de vorige bewaard als *.prev), agent-dist in %s/agent-dist
nl|m_dg_dry_helpers|de root-hulpprogramma's en toutwaf-helperd installeren in %s, de rc.d-scripts in /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
nl|m_dg_keep_installer|toutwaf-install kon niet worden bewaard: download install-freebsd.sh opnieuw om bij te werken
nl|m_dg_dry_portacl|kldload mac_portacl; sysctl.conf-blok toutwaf-portacl met security.mac.portacl.rules voor het data plane
nl|m_dg_portacl_fail|mac_portacl kon niet worden geladen: het data plane heeft de poorten onder 1024 nodig (zie docs/design/freebsd.md)
nl|m_dg_dry_pf|de ankers van ToutWAF toevoegen aan /etc/pf.conf (eerst gecontroleerd met pfctl -n, het vorige bestand bewaard)
nl|m_dg_dry_services|sysrc <service>_enable=YES en service <service> restart voor: %s
nl|m_dg_svc_fail|dienst %s is niet gestart: zie %s
nl|m_dg_agent_refused|de ToutWAF-agent is niet op deze node geïnstalleerd (--no-agent): hij kan de DNS-rol pas opnemen als u het installatieprogramma uitvoert met --update --agent
nl|m_dg_agent_present|de ToutWAF-agent is al op deze machine geïnstalleerd: blijft zoals hij is
nl|m_dg_agent_enrolled|ToutWAF-agent geïnstalleerd en aangemeld als '%s': hij opent geen poort en heeft geen rol; de console geeft hem er een (DNS > Servers)
nl|m_dg_agent_notinstalled|de ToutWAF-agent is niet op deze node geïnstalleerd: %s. De node werkt zoals voorheen; voer het installatieprogramma uit met --update om het opnieuw te proberen
ru|m_title|Установщик ToutWAF для FreeBSD
ru|m_not_freebsd|Этот установщик предназначен для FreeBSD (uname сообщает %s)
ru|m_root|Запустите от root (или используйте --dry-run)
ru|m_system|Система: FreeBSD ABI %s, возможности: %s
ru|m_dry|Пробный запуск: ничего не изменяется
ru|m_abi_unmirrored|ABI %s нет в зеркале (14 и 15, amd64 и aarch64): только репозиторий FreeBSD
ru|m_mirror_off|Репозиторий пакетов ToutWAF отключён: только репозиторий FreeBSD
ru|m_mirror_down|Репозиторий пакетов ToutWAF не отвечает (%s): используется репозиторий FreeBSD
ru|m_mirror_ok|Источник пакетов: репозиторий ToutWAF (с подписью, отпечаток ключа встроен), запасной — репозиторий FreeBSD
ru|m_oversize|Сборка %s из репозитория ToutWAF (%s частей, каждая проверена)
ru|m_oversize_skip|Не удалось использовать большие пакеты репозитория ToutWAF (%s): они берутся из репозитория FreeBSD
ru|m_pkgs|Пакеты: %s
ru|m_pkg_fail|pkg install завершилась с ошибкой (см. выше): повторите с --no-mirror, чтобы использовать только репозиторий FreeBSD
ru|m_compat_install|Плоскость данных собрана для FreeBSD 14 и требует libutil.so.9, которой нет в этой системе: устанавливается %s
ru|m_compat_fail|Не удалось установить пакет %s (см. выше), поэтому плоскость данных не запустится: отсутствует libutil.so.9. Установите его командой: pkg install %s и повторите запуск установщика
ru|m_compat_still|libutil.so.9 по-прежнему отсутствует после установки %s: плоскость данных не запустится
ru|m_dg_dry_compat|в FreeBSD 15 и новее: pkg install %s, если плоскости данных нужна libutil.so.9, а в системе её нет
ru|m_pkg_bootstrap|Установка pkg (начальная загрузка из репозитория FreeBSD)
ru|m_pkg_bootstrap_fail|pkg отсутствует и не удалось его установить (см. выше): установите его командой pkg bootstrap и повторите запуск установщика
ru|m_user_dirs|Пользователь и каталоги готовы (%s)
ru|m_fetch|Загрузка ToutWAF %s (%s)
ru|m_no_release|Канал релизов недоступен (%s)
ru|m_no_asset|У ToutWAF %s нет сборки FreeBSD для %s: см. docs/design/freebsd.md
ru|m_sha_ok|SHA-256 проверен
ru|m_sha_bad|SHA-256 архива не совпадает: установка отклонена
ru|m_yanked|Версия %s отозвана (yanked) и не должна устанавливаться. Установите текущую версию или добавьте --force, чтобы обойти.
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
ru|m_archive_ver|Архив относится к версии %s, а объявлена версия %s: зеркало подставляет старый подписанный выпуск? Ничего не установлено и не изменено
ru|m_downgrade|Версия %s старше установленной %s: для понижения используйте --force. Ничего не изменено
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
ru|m_dg_dry_remove|остановить и отключить toutwaf_helpers toutwaf_dp toutwaf_cp, удалить скрипты rc.d, якоря pf, программы и вспомогательные программы
ru|m_dg_dry_probe|проверил бы %s/meta.conf (тайм-аут %ss) и включил бы репозиторий ToutWAF, если он отвечает
ru|m_dg_dry_repo|записать %s/repos/toutwaf.conf (url %s, signature_type fingerprints, priority 10) и встроенный отпечаток %s
ru|m_dg_dry_bootstrap|pkg bootstrap, если /usr/local/sbin/pkg отсутствует
ru|m_dg_pkg_upd|не удалось обновить пакеты (см. выше); программы всё равно обновляются
ru|m_dg_dry_user|pw groupadd/useradd %s (без оболочки входа, домашний каталог %s), создать %s/{bin,conf,data,logs} и каталоги состояния вспомогательных программ
ru|m_dg_tarball_nosig|--tarball: архив не проверяется по подписи; используйте только для файла, который вы проверили сами
ru|m_dg_dry_download|прочитал бы channel.json, загрузил бы toutwaf-freebsd-%s.tar.gz и проверил бы SHA256SUMS и его подпись
ru|m_dg_rel_missing|%s отсутствует в выпуске
ru|m_dg_install_fail|не удаётся установить %s
ru|m_dg_dry_bins|установить toutwaf-dp toutwaf-cp toutwafctl в %s (предыдущие сохраняются как *.prev), agent-dist в %s/agent-dist
ru|m_dg_dry_helpers|установить вспомогательные программы root и toutwaf-helperd в %s, скрипты rc.d в /usr/local/etc/rc.d, newsyslog.conf.d/toutwaf.conf
ru|m_dg_keep_installer|не удалось сохранить toutwaf-install: для обновления загрузите install-freebsd.sh заново
ru|m_dg_dry_portacl|kldload mac_portacl; блок toutwaf-portacl в sysctl.conf с security.mac.portacl.rules для плоскости данных
ru|m_dg_portacl_fail|не удалось загрузить mac_portacl: плоскости данных нужны порты ниже 1024 (см. docs/design/freebsd.md)
ru|m_dg_dry_pf|добавить якоря ToutWAF в /etc/pf.conf (сначала проверка через pfctl -n, прежний файл сохраняется)
ru|m_dg_dry_services|sysrc <service>_enable=YES и service <service> restart для: %s
ru|m_dg_svc_fail|служба %s не запустилась: см. %s
ru|m_dg_agent_refused|агент ToutWAF не установлен на этом узле (--no-agent): он не сможет взять роль DNS, пока вы не запустите установщик с --update --agent
ru|m_dg_agent_present|агент ToutWAF уже установлен на этой машине: оставлен как есть
ru|m_dg_agent_enrolled|агент ToutWAF установлен и зарегистрирован как '%s': он не открывает портов и не имеет роли; роль назначит консоль (DNS > Серверы)
ru|m_dg_agent_notinstalled|агент ToutWAF не установлен на этом узле: %s. Узел работает как прежде; запустите установщик с --update, чтобы повторить попытку
zh|m_title|ToutWAF FreeBSD 安装程序
zh|m_not_freebsd|此安装程序仅适用于 FreeBSD（uname 返回 %s）
zh|m_root|请以 root 身份运行（或使用 --dry-run）
zh|m_system|系统：FreeBSD ABI %s，功能：%s
zh|m_dry|试运行：不做任何更改
zh|m_abi_unmirrored|镜像不含 ABI %s（14 与 15，amd64 与 aarch64）：仅使用 FreeBSD 官方仓库
zh|m_mirror_off|已禁用 ToutWAF 软件包仓库：仅使用 FreeBSD 官方仓库
zh|m_mirror_down|ToutWAF 软件包仓库无响应（%s）：改用 FreeBSD 官方仓库
zh|m_mirror_ok|软件包来源：ToutWAF 仓库（已签名，内置密钥指纹），FreeBSD 官方仓库作为备用
zh|m_oversize|正在从 ToutWAF 仓库合并 %s（%s 个分块，均已校验）
zh|m_oversize_skip|无法使用 ToutWAF 仓库中的大型软件包（%s）：改从 FreeBSD 官方仓库获取
zh|m_pkgs|软件包：%s
zh|m_pkg_fail|pkg install 失败（见上文）：请加 --no-mirror 重试，仅使用 FreeBSD 官方仓库
zh|m_compat_install|数据平面是为 FreeBSD 14 编译的，需要 libutil.so.9，而本系统没有：正在安装 %s
zh|m_compat_fail|无法安装软件包 %s（见上文），因此数据平面无法启动：缺少 libutil.so.9。请执行：pkg install %s，然后重新运行此安装程序
zh|m_compat_still|安装 %s 后仍缺少 libutil.so.9：数据平面无法启动
zh|m_dg_dry_compat|在 FreeBSD 15 及更高版本：当数据平面需要 libutil.so.9 而系统没有时，执行 pkg install %s
zh|m_pkg_bootstrap|正在安装 pkg 工具（从 FreeBSD 仓库引导）
zh|m_pkg_bootstrap_fail|缺少 pkg 工具且无法引导安装（见上文）：请用 pkg bootstrap 安装后重新运行此安装程序
zh|m_user_dirs|用户和目录已就绪（%s）
zh|m_fetch|正在下载 ToutWAF %s（%s）
zh|m_no_release|无法访问发布通道（%s）
zh|m_no_asset|ToutWAF %s 没有适用于 %s 的 FreeBSD 构建：参见 docs/design/freebsd.md
zh|m_sha_ok|SHA-256 校验通过
zh|m_sha_bad|压缩包的 SHA-256 不匹配：拒绝安装
zh|m_yanked|版本 %s 已被撤回（yanked），不应安装。请安装当前版本，或添加 --force 强制安装。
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
zh|m_archive_ver|归档的版本是 %s，但公布的版本是 %s：是否有镜像在重放旧的已签名版本？未安装或修改任何内容
zh|m_downgrade|版本 %s 比已安装的 %s 旧：使用 --force 降级。未做任何更改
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
zh|m_dg_dry_remove|停止并禁用 toutwaf_helpers toutwaf_dp toutwaf_cp，删除 rc.d 脚本、pf 锚点、程序和辅助程序
zh|m_dg_dry_probe|将探测 %s/meta.conf（超时 %ss），若有响应则启用 ToutWAF 仓库
zh|m_dg_dry_repo|写入 %s/repos/toutwaf.conf（url %s，signature_type fingerprints，priority 10）和内置指纹 %s
zh|m_dg_dry_bootstrap|若缺少 /usr/local/sbin/pkg 则执行 pkg bootstrap
zh|m_dg_pkg_upd|无法更新软件包（见上文）；程序仍会更新
zh|m_dg_dry_user|pw groupadd/useradd %s（无登录 shell，主目录 %s），创建 %s/{bin,conf,data,logs} 及辅助程序的状态目录
zh|m_dg_tarball_nosig|--tarball：不会用签名校验归档；仅用于您自行验证过的文件
zh|m_dg_dry_download|将读取 channel.json，下载 toutwaf-freebsd-%s.tar.gz，并验证 SHA256SUMS 及其签名
zh|m_dg_rel_missing|版本中缺少 %s
zh|m_dg_install_fail|无法安装 %s
zh|m_dg_dry_bins|将 toutwaf-dp toutwaf-cp toutwafctl 安装到 %s（旧版本保留为 *.prev），agent-dist 安装到 %s/agent-dist
zh|m_dg_dry_helpers|将 root 辅助程序和 toutwaf-helperd 安装到 %s，rc.d 脚本安装到 /usr/local/etc/rc.d，以及 newsyslog.conf.d/toutwaf.conf
zh|m_dg_keep_installer|无法保留 toutwaf-install：如需更新请重新下载 install-freebsd.sh
zh|m_dg_dry_portacl|kldload mac_portacl；在 sysctl.conf 中为数据平面写入 toutwaf-portacl 段及 security.mac.portacl.rules
zh|m_dg_portacl_fail|无法加载 mac_portacl：数据平面需要 1024 以下的端口（见 docs/design/freebsd.md）
zh|m_dg_dry_pf|将 ToutWAF 的锚点添加到 /etc/pf.conf（先用 pfctl -n 检查，保留原文件）
zh|m_dg_dry_services|对以下服务执行 sysrc <service>_enable=YES 和 service <service> restart：%s
zh|m_dg_svc_fail|服务 %s 未能启动：见 %s
zh|m_dg_agent_refused|此节点未安装 ToutWAF 代理（--no-agent）：在使用 --update --agent 运行安装程序之前无法承担 DNS 角色
zh|m_dg_agent_present|此机器已安装 ToutWAF 代理：保持不变
zh|m_dg_agent_enrolled|ToutWAF 代理已安装并以 '%s' 注册：它不开放任何端口，也没有角色；由控制台分配（DNS > 服务器）
zh|m_dg_agent_notinstalled|此节点未安装 ToutWAF 代理：%s。节点照常工作；可使用 --update 运行安装程序重试
ar|m_title|مثبّت ToutWAF لنظام FreeBSD
ar|m_not_freebsd|هذا المثبّت لنظام FreeBSD فقط (uname يعيد %s)
ar|m_root|شغّل السكربت بصلاحيات root (أو استخدم --dry-run)
ar|m_system|النظام: FreeBSD ABI %s، الميزات: %s
ar|m_dry|تشغيل تجريبي: لن يتم تغيير أي شيء
ar|m_abi_unmirrored|ABI %s غير موجودة في المرآة (14 و15، amd64 وaarch64): مستودع FreeBSD الرسمي فقط
ar|m_mirror_off|مستودع حزم ToutWAF معطّل: مستودع FreeBSD فقط
ar|m_mirror_down|مستودع حزم ToutWAF لا يستجيب (%s): يُستخدم مستودع FreeBSD بدلا منه
ar|m_mirror_ok|مصدر الحزم: مستودع ToutWAF (موقّع وبصمة المفتاح مضمّنة) ومستودع FreeBSD احتياطا
ar|m_oversize|جارٍ تجميع %s من مستودع ToutWAF (%s أجزاء، كل جزء تم التحقق منه)
ar|m_oversize_skip|تعذّر استخدام الحزم الكبيرة من مستودع ToutWAF (%s): ستُجلب من مستودع FreeBSD الرسمي
ar|m_pkgs|الحزم: %s
ar|m_pkg_fail|فشل pkg install (انظر أعلاه): أعد التشغيل مع --no-mirror لاستخدام مستودع FreeBSD فقط
ar|m_compat_install|مستوى البيانات مبني لنظام FreeBSD 14 ويحتاج إلى libutil.so.9 غير الموجودة في هذا النظام: جارٍ تثبيت %s
ar|m_compat_fail|تعذّر تثبيت الحزمة %s (انظر أعلاه) ولذلك لا يمكن تشغيل مستوى البيانات: libutil.so.9 غير موجودة. ثبّتها بالأمر: pkg install %s ثم أعد تشغيل هذا المثبّت
ar|m_compat_still|ما زالت libutil.so.9 غير موجودة بعد تثبيت %s: لا يمكن تشغيل مستوى البيانات
ar|m_dg_dry_compat|على FreeBSD 15 وما بعده: pkg install %s عندما يحتاج مستوى البيانات إلى libutil.so.9 ولا تكون موجودة في النظام
ar|m_pkg_bootstrap|جارٍ تثبيت أداة pkg (تهيئة من مستودع FreeBSD)
ar|m_pkg_bootstrap_fail|أداة pkg غير موجودة وتعذّر تثبيتها (انظر أعلاه): ثبّتها باستخدام pkg bootstrap ثم أعد تشغيل هذا المثبّت
ar|m_user_dirs|المستخدم والمجلدات جاهزة (%s)
ar|m_fetch|تنزيل ToutWAF %s (%s)
ar|m_no_release|تعذّر الوصول إلى قناة الإصدارات (%s)
ar|m_no_asset|لا يوجد إصدار FreeBSD من ToutWAF %s لـ %s: انظر docs/design/freebsd.md
ar|m_sha_ok|تم التحقق من SHA-256
ar|m_sha_bad|SHA-256 للأرشيف غير مطابق: تم رفض التثبيت
ar|m_yanked|تم سحب الإصدار %s (yanked) ولا يجب تثبيته. ثبّت الإصدار الحالي أو أضف --force للتجاوز.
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
ar|m_archive_ver|الأرشيف خاص بالإصدار %s بينما الإصدار المعلن هو %s: هل يعيد خادم مرآة بث إصدار موقّع قديم؟ لم يتم تثبيت أو تغيير أي شيء
ar|m_downgrade|الإصدار %s أقدم من المثبّت %s: استخدم --force للرجوع. لم يتم تغيير أي شيء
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
ar|m_dg_dry_remove|إيقاف toutwaf_helpers وtoutwaf_dp وtoutwaf_cp وتعطيلها، وإزالة سكربتات rc.d ومراسي pf والبرامج والمساعدات
ar|m_dg_dry_probe|سيُستطلع %s/meta.conf (المهلة %ss) ويُفعَّل مستودع ToutWAF إذا استجاب
ar|m_dg_dry_repo|كتابة %s/repos/toutwaf.conf (url %s، signature_type fingerprints، priority 10) والبصمة المدمجة %s
ar|m_dg_dry_bootstrap|pkg bootstrap عند غياب /usr/local/sbin/pkg
ar|m_dg_pkg_upd|تعذّر تحديث الحزم (انظر أعلاه)؛ تُحدَّث البرامج رغم ذلك
ar|m_dg_dry_user|pw groupadd/useradd %s (بلا صدفة دخول، والمجلد الرئيسي %s)، وإنشاء %s/{bin,conf,data,logs} ومجلدات حالة المساعدات
ar|m_dg_tarball_nosig|--tarball: لا يُتحقق من الأرشيف بتوقيع؛ استخدمه فقط لملف تحققت منه بنفسك
ar|m_dg_dry_download|سيُقرأ channel.json ويُنزَّل toutwaf-freebsd-%s.tar.gz ويُتحقق من SHA256SUMS وتوقيعه
ar|m_dg_rel_missing|%s مفقود من الإصدار
ar|m_dg_install_fail|يتعذّر تثبيت %s
ar|m_dg_dry_bins|تثبيت toutwaf-dp وtoutwaf-cp وtoutwafctl في %s (تُحفظ السابقة باسم *.prev)، وagent-dist في %s/agent-dist
ar|m_dg_dry_helpers|تثبيت مساعدات root وtoutwaf-helperd في %s، وسكربتات rc.d في /usr/local/etc/rc.d، وnewsyslog.conf.d/toutwaf.conf
ar|m_dg_keep_installer|تعذّر الاحتفاظ بـ toutwaf-install: نزّل install-freebsd.sh مجددًا للتحديث
ar|m_dg_dry_portacl|kldload mac_portacl؛ كتلة toutwaf-portacl في sysctl.conf مع security.mac.portacl.rules لطبقة البيانات
ar|m_dg_portacl_fail|تعذّر تحميل mac_portacl: تحتاج طبقة البيانات إلى المنافذ دون 1024 (انظر docs/design/freebsd.md)
ar|m_dg_dry_pf|إضافة مراسي ToutWAF إلى /etc/pf.conf (يُتحقق أولًا باستخدام pfctl -n، ويُحتفظ بالملف السابق)
ar|m_dg_dry_services|sysrc <service>_enable=YES وservice <service> restart لـ: %s
ar|m_dg_svc_fail|لم تبدأ الخدمة %s: انظر %s
ar|m_dg_agent_refused|وكيل ToutWAF غير مثبّت على هذه العقدة (--no-agent): لا يمكنه تولّي دور DNS حتى تشغّل برنامج التثبيت مع --update --agent
ar|m_dg_agent_present|وكيل ToutWAF مثبّت مسبقًا على هذا الجهاز: تُرك كما هو
ar|m_dg_agent_enrolled|تم تثبيت وكيل ToutWAF وتسجيله باسم '%s': لا يفتح أي منفذ وليس له دور؛ تمنحه لوحة التحكم دورًا (DNS > الخوادم)
ar|m_dg_agent_notinstalled|لم يُثبَّت وكيل ToutWAF على هذه العقدة: %s. تعمل العقدة كما في السابق؛ شغّل برنامج التثبيت مع --update لإعادة المحاولة
TW_CATALOG
}
CATALOG="$(read_catalog)"
t() {
  _key="$1"; shift
  _line="$(printf '%s\n' "$CATALOG" | grep -m1 "^${LANG_CODE:-en}|$_key|" || true)"
  [ -n "$_line" ] || _line="$(printf '%s\n' "$CATALOG" | grep -m1 "^en|$_key|" || true)"
  _fmt="${_line#*|*|}"; [ -n "$_line" ] || _fmt="$_key"
  printf -- "$_fmt" "$@"
}
say() { printf '%s\n' "$*"; }
info() { printf '  - %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'toutwaf-install: error: %s\n' "$*" >&2; exit 1; }
act() { if [ "$DRY" = 1 ]; then say "DRY-RUN: $*"; else "$@"; fi; }
p() { printf '%s' "$ROOT$1"; }

detect_lang() {
  [ -n "$LANG_CODE" ] || LANG_CODE="$(printf '%s' "${LC_ALL:-${LANG:-en}}" | sed -E 's/^([a-z]{2}).*/\1/')"
  case "$LANG_CODE" in en|fr|es|de|it|pt|nl|ru|zh|ar) ;; *) LANG_CODE=en;; esac
}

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

emit_rc() {
  d="$1"; mkdir -p "$d"
  cat >"$d/toutwaf_dp" <<'EOF_DP'
#!/bin/sh
# PROVIDE: toutwaf_dp
# REQUIRE: NETWORKING pf toutwaf_cp
# KEYWORD: shutdown

. /etc/rc.subr

name="toutwaf_dp"
rcvar="toutwaf_dp_enable"
desc="ToutWAF data plane (reverse proxy / WAF)"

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

. /etc/rc.subr

name="toutwaf_cp"
rcvar="toutwaf_cp_enable"
desc="ToutWAF control plane (console and API)"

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
emit_helpers() {
  d="$1"; mkdir -p "$d"
  cat >"$d/toutwaf-fw" <<'EOF_H1'
#!/bin/sh
# toutwaf-fw-proto: 1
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
set -u
DATA_DIR='@DATA_DIR@'
ETC="${TOUTWAF_ETC:-/etc}"; ZONEINFO="${TOUTWAF_ZONEINFO:-/usr/share/zoneinfo}"
LOCALETC="${TOUTWAF_LOCALETC:-/usr/local/etc}"
REQ="$DATA_DIR/time-request"; RES="$DATA_DIR/time-result.json"
MIN_EPOCH=1767225600; MAX_EPOCH=4102444800
MAX_SERVERS=8
have() { command -v "$1" >/dev/null 2>&1; }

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
  z="$(printf '%s' "$t" | sed -E -n 's/.*(Z|[+-][0-9][0-9]:[0-9][0-9])$/\1/p')"
  [ -n "$z" ] || return 1
  base="$(printf '%s' "$t" | sed -E 's/\.[0-9]+(Z|[+-][0-9][0-9]:[0-9][0-9])$/\1/; s/(Z|[+-][0-9][0-9]:[0-9][0-9])$//')"
  case "$z" in Z) zz="+0000";; *) zz="$(printf '%s' "$z" | tr -d ':')";; esac
  EPOCH="$(date -j -f '%Y-%m-%dT%H:%M:%S%z' "$base$zz" +%s 2>/dev/null)" || return 1
  printf '%s' "$EPOCH" | grep -Eq '^[0-9]+$' && [ "$EPOCH" -ge "$MIN_EPOCH" ] && [ "$EPOCH" -le "$MAX_EPOCH" ]
}

ntp_backend() {
  if [ -n "${TOUTWAF_NTP_BACKEND:-}" ]; then echo "$TOUTWAF_NTP_BACKEND"; return; fi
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

jesc() { printf '%s' "$1" | tr -d '\000-\037' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | cut -c1-1500; }
answer() {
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
    set-ntp-servers)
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
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
REQ="$DATA_DIR/upgrade-request"; STATUS="$DATA_DIR/upgrade-status"; LOGF="$DATA_DIR/upgrade.log"; INSTLOG="$DATA_DIR/upgrade-installer.log"
CONF_DIR="$(dirname "$BIN_DIR")/conf"
STATE_DIR="${TOUTWAF_UPGRADE_STATE:-/var/db/toutwaf-upgrade}"
OUT="$STATE_DIR/installer.out"; RCF="$STATE_DIR/installer.rc"; PIDF="$STATE_DIR/installer.pid"
VERSION_RE='^(0|[1-9][0-9]{0,8})(\.(0|[1-9][0-9]{0,8})){2,3}(-(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)(\.(0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?$'
valid_version() { case "$1" in *[!0-9A-Za-z.-]*) return 1;; esac; [ "${#1}" -le 60 ] || return 1; printf '%s' "$1" | grep -Eq "$VERSION_RE" || return 1; case "$1" in *-*) [ "${#1}" -le 60 ] && pre="${1#*-}"; [ "${#pre}" -le 41 ];; esac; }
valid_request_version() { [ "$1" = latest ] || valid_version "$1"; }
valid_channel() { [ "$1" = stable ] || [ "$1" = dev ]; }
valid_comp() { [ "$1" = all ] || [ "$1" = cp ] || [ "$1" = dp ]; }
valid_job() { [ -z "$1" ] || { [ "${#1}" -le 64 ] && printf '%s' "$1" | grep -Eq '^[A-Za-z0-9_-]+$'; }; }

S_STATE=""; S_PHASE=""; S_CHANNEL=""; S_FROM=""; S_TO=""; S_JOB=""; S_MSG=""; S_STARTED=""; S_FINISHED=""
PLOG=""; PRIV=""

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
    c=stable
    case "${TW_DESIRED_ENGINE_CHANNEL:-}" in
      stable|dev) c="$TW_DESIRED_ENGINE_CHANNEL";;
      *) case "$v" in *-dev|*-dev.*) c=dev;; esac;;
    esac
    printf 'PROTO=2\nCOMPONENT=dp\nCHANNEL=%s\nVERSION=%s\nALLOW_DOWNGRADE=0\nJOB=\n' "$c" "$v" >"$REQ.tmp" && mv -f "$REQ.tmp" "$REQ"
    echo "toutwaf-upgrade: upgrade to $v requested (applied by toutwaf_helpers)";;
  recover)
    [ -f "$STATUS" ] || exit 0
    st="$(sed -n 's/^STATE=//p' "$STATUS" | head -n1)"
    case "$st" in queued|running) ;; *) exit 0;; esac
    S_CHANNEL="$(sed -n 's/^CHANNEL=//p' "$STATUS" | head -n1)"; S_FROM="$(sed -n 's/^FROM=//p' "$STATUS" | head -n1)"
    S_JOB="$(sed -n 's/^JOB=//p' "$STATUS" | head -n1)"; S_STARTED="$(sed -n 's/^STARTED=//p' "$STATUS" | head -n1)"
    S_PHASE="Done"; ver="$(sed -n 's/^TO=//p' "$STATUS" | head -n1)"
    PLOG="$(mktemp "$STATE_DIR/log.XXXXXX" 2>/dev/null)" || PLOG=""
    [ -z "$PLOG" ] || cp "$LOGF" "$PLOG" 2>/dev/null
    if [ -f "$RCF" ]; then finish "$(cat "$RCF" 2>/dev/null || echo 1)"; rm -f "$PLOG"; exit 0; fi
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
    else
      ver="$(head -n1 "$PRIV" | tr -d '\r')"; comp=dp; chan=stable; dg=0; job=""; xonly=""
    fi
    : >"$PLOG"; put_file "$LOGF" </dev/null; put_file "$INSTLOG" </dev/null
    S_JOB="$job"; S_CHANNEL="$chan"; S_TO="$ver"
    { valid_comp "$comp" && valid_channel "$chan" && valid_request_version "$ver" && valid_job "$job"; } || { S_JOB=""; fail "invalid update request"; }
    write_status
    plog "update requested: component=$comp channel=$chan version=$ver"
    if [ "$dg" = 1 ]; then fail "a downgrade is not offered on FreeBSD (run the installer by hand with --version and --force). Nothing was changed"; fi
    if [ "$xonly" = 1 ]; then
      S_STATE=succeeded; S_PHASE=Done; S_MSG="there are no extras for FreeBSD: nothing to install"; S_FINISHED="$(date +%s)"; write_status; plog "$S_MSG"; exit 0
    fi
    INST="$BIN_DIR/toutwaf-install"
    [ -x "$INST" ] || fail "the installer $INST is missing: run the installer once more by hand"
    set -- --update --yes --no-packages --component "$comp" --channel "$chan"
    [ "$ver" = latest ] || set -- "$@" --version "$ver"
    base="$(sed -n 's/^BASE_URL=//p' "$CONF_DIR/installer.conf" 2>/dev/null | head -n1 | tr -d '\r"'"'"'')"
    case "$base" in http://*|https://*) case "$base" in *[!A-Za-z0-9._~:/?#@!$\&=+%,-]*) ;; *) set -- "$@" --base-url "$base";; esac;; esac
    S_PHASE="Running the installer"; write_status
    rm -f "$OUT" "$RCF"
    exec >/dev/null 2>&1 </dev/null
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
  cat >"$d/toutwaf-patch" <<'EOF_H7'
#!/bin/sh
# toutwaf-patch-proto: 1
set -u
DATA_DIR='@DATA_DIR@'; BIN_DIR='@BIN_DIR@'
CONF_DIR="${BIN_DIR%/bin}/conf"; STATE_DIR="${TOUTWAF_PATCH_STATE:-/var/db/toutwaf-patch}"
[ "$(id -u)" -eq 0 ] || { echo "toutwaf-patch must run as root" >&2; exit 1; }
CTL="$BIN_DIR/toutwafctl"
[ -x "$CTL" ] || { echo "toutwaf-patch: $CTL is missing" >&2; exit 1; }
case "${1:-}" in
  run) exec "$CTL" patch-host run --data-dir "$DATA_DIR" --bin-dir "$BIN_DIR" --conf-dir "$CONF_DIR" --state-dir "$STATE_DIR";;
  status) exec "$CTL" patch-host status --data-dir "$DATA_DIR";;
  *) echo "usage: toutwaf-patch run|status" >&2; exit 2;;
esac
EOF_H7
  cat >"$d/toutwaf-helperd" <<'EOF_H6'
#!/bin/sh
set -u
DATA_DIR="${DATA_DIR:-@DATA_DIR@}"; BIN_DIR="${BIN_DIR:-@BIN_DIR@}"
INTERVAL="${TOUTWAF_HELPERD_INTERVAL:-1}"; IFNET_MARK="${TOUTWAF_HELPERD_IFNET:-/var/run/toutwaf-ifnet}"
PATCH_FIRST="${TOUTWAF_HELPERD_PATCH_FIRST:-60}"; PATCH_EVERY="${TOUTWAF_HELPERD_PATCH_EVERY:-300}"
log() { printf '%s toutwaf-helperd: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

helper_for() {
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
    if [ -e "$DATA_DIR/$req" ] || [ -L "$DATA_DIR/$req" ]; then slow=1; fi
  done
  return $slow
}

addr_sig() {
  if [ -n "${TOUTWAF_HELPERD_ADDRSIG:-}" ]; then sh -c "$TOUTWAF_HELPERD_ADDRSIG" 2>/dev/null; return; fi
  ifconfig -a 2>/dev/null | awk '/^[a-z0-9_.]+:/ { sub(/:.*/, ""); print; next } /^[ \t]+inet6? / { print $1, $2 }' | cksum
}
LAST_SIG=""; TICK=0; RELOAD_FAILS=0; BURST=0
watch_addresses() {
  if [ -e "$IFNET_MARK" ]; then rm -f "$IFNET_MARK"; BURST=3; fi
  TICK=$((TICK + 1))
  if [ "$BURST" -gt 0 ]; then BURST=$((BURST - 1)); elif [ "$TICK" -lt 5 ]; then return 0; fi
  TICK=0
  [ -f "$DATA_DIR/firewall/toutwaf-fw.nft" ] && [ -x "$BIN_DIR/toutwaf-fw" ] || return 0
  sig="$(addr_sig)"
  if [ -z "$LAST_SIG" ]; then LAST_SIG="$sig"; return 0; fi
  [ "$sig" = "$LAST_SIG" ] && return 0
  log "an address or an interface changed: loading the firewall rules again"
  if "$BIN_DIR/toutwaf-fw" reload; then LAST_SIG="$sig"; RELOAD_FAILS=0
  else
    RELOAD_FAILS=$((RELOAD_FAILS + 1)); log "toutwaf-fw reload failed (attempt $RELOAD_FAILS)"
    [ "$RELOAD_FAILS" -lt 3 ] || { LAST_SIG="$sig"; RELOAD_FAILS=0; }
  fi
}

NEXT_PATCH=0; PATCH_PID=""
watch_patch() {
  [ -x "$BIN_DIR/toutwaf-patch" ] || return 0
  now="$(date +%s)"
  if [ "$NEXT_PATCH" = 0 ]; then NEXT_PATCH=$((now + PATCH_FIRST)); fi
  [ "$now" -ge "$NEXT_PATCH" ] || return 0
  if [ -n "$PATCH_PID" ] && kill -0 "$PATCH_PID" 2>/dev/null; then return 0; fi
  NEXT_PATCH=$((now + PATCH_EVERY))
  "$BIN_DIR/toutwaf-patch" run </dev/null &
  PATCH_PID=$!
}

boot_steps
rm -f "$IFNET_MARK"
LAST_SIG="$(addr_sig)"
if [ -n "${TOUTWAF_HELPERD_ONCE:-}" ]; then pass; exit 0; fi
log "watching $DATA_DIR"
while :; do
  if pass; then sleep "$INTERVAL"; else sleep 5; fi
  watch_addresses
  watch_patch
done
EOF_H6
  for f in toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-upgrade toutwaf-patch toutwaf-helperd; do
    sed -e "s|@DATA_DIR@|$DATA_DIR|g" -e "s|@BIN_DIR@|$BIN_DIR|g" "$d/$f" >"$d/$f.tmp" && mv -f "$d/$f.tmp" "$d/$f"
    chmod 0755 "$d/$f"
  done
}

usage() {
  cat <<'EOF_USAGE'
Options:  --dry-run  --yes  --features LIST  --no-mirror  --repo-url URL  --packages-only  --no-packages  --no-start  --no-portacl  --no-pf
          --update [--force]  --uninstall [--purge]  --channel stable|dev  --version X.Y.Z[.W]  --tarball FILE  --base-url URL  --lang CODE
          --home DIR  --component all|cp|dp  --cp-url URL  --enroll-token T  --cp-ca FILE  --agent  --no-agent
          --public-host H  --cp-port N  --http-port N  --https-port N  --emit-rc DIR  --emit-helpers DIR
EOF_USAGE
}
need_value() { [ $# -ge 2 ] || { detect_lang; die "$(t m_bad_value "$1" "")"; }; }
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1;; --yes|-y) YES=1;; --no-mirror) MIRROR=0;; --packages-only) PKGONLY=1;; --no-packages) NOPKG=1;;
    --no-agent) NO_AGENT=1; WITH_AGENT=0;; --agent) WITH_AGENT=1; NO_AGENT=0;;
    --no-start) NOSTART=1;; --no-portacl) NOPORTACL=1;; --no-pf) NOPF=1;;
    --update) ACTION=update;; --force) FORCE=1;; --uninstall) ACTION=uninstall;; --purge) PURGE=1;;
    --features) need_value "$@"; shift; FEATURES="$1"; FEAT_GIVEN=1;; --repo-url) need_value "$@"; shift; REPO_BASE="$1";;
    --channel) need_value "$@"; shift; CHANNEL="$1";; --version) need_value "$@"; shift; WANT_VERSION="$1";;
    --tarball) need_value "$@"; shift; TARBALL="$1";; --base-url) need_value "$@"; shift; BASE_URL="$1";;
    --lang) need_value "$@"; shift; LANG_CODE="$1";; --home) need_value "$@"; shift; HOME_DIR="$1";;
    --component) need_value "$@"; shift; COMPONENT="$1";;
    --cp-url) need_value "$@"; shift; CP_URL="$1";; --enroll-token) need_value "$@"; shift; ENROLL_TOKEN="$1";; --cp-ca) need_value "$@"; shift; CP_CA="$1";;
    --public-host) need_value "$@"; shift; PUBLIC_HOST="$1";;
    --cp-port) need_value "$@"; shift; CP_PORT="$1";; --http-port) need_value "$@"; shift; HTTP_PORT="$1";; --https-port) need_value "$@"; shift; HTTPS_PORT="$1";;
    --emit-rc) need_value "$@"; shift; EMIT="$1";; --emit-helpers) need_value "$@"; shift; EMIT_HELPERS="$1";;
    -h|--help) usage; exit 0;;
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

[ "$(uname -s)" = FreeBSD ] || die "$(t m_not_freebsd "$(uname -s)")"
[ "$DRY" = 1 ] || [ "$(id -u)" = 0 ] || die "$(t m_root)"
ABI="$(pkg config ABI 2>/dev/null || true)"
[ -n "$ABI" ] || ABI="FreeBSD:$(freebsd-version -u 2>/dev/null | cut -d. -f1):$(uname -p | sed 's/arm64/aarch64/')"
MAJOR="$(printf '%s' "$ABI" | cut -d: -f2)"; ARCH="$(printf '%s' "$ABI" | cut -d: -f3)"
case "$ARCH" in amd64) ARCHN=amd64;; aarch64|arm64) ARCHN=arm64;; *) ARCHN="$ARCH";; esac
if [ "$ACTION" = update ] && [ "$FEAT_GIVEN" = 0 ] && [ -r "$(p "$HOME_DIR/conf/installer.conf")" ]; then
  _f="$(sed -n 's/^FEATURES=//p' "$(p "$HOME_DIR/conf/installer.conf")" | head -n1 | tr -cd 'a-z,')"
  [ -z "$_f" ] || FEATURES="$_f"
fi
say "$(t m_title)"
say "$(t m_system "$ABI" "$FEATURES")"
[ "$DRY" = 0 ] || say "$(t m_dry)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/toutwaf-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT INT TERM

dl() {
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
write_if_absent() {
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

pf_remove_blocks() {
  [ -f "$1" ] || return 0
  awk '/^# BEGIN toutwaf( |$)/{skip=1} /^# BEGIN toutwaf-filter( |$)/{skip=1} !skip{print} /^# END toutwaf(-filter)?( |$)/{skip=0}' "$1" >"$1.toutwaf.tmp" && mv -f "$1.toutwaf.tmp" "$1"
}
do_uninstall() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_remove)"; return 0; fi
  for s in toutwaf_helpers toutwaf_dp toutwaf_cp; do service "$s" onestop >/dev/null 2>&1 || true; sysrc -x "${s}_enable" >/dev/null 2>&1 || true; done
  if [ -z "$ROOT" ] && [ -f "$CONF_DIR/agent-by-installer" ] && [ -x /usr/local/sbin/toutwaf-agent ]; then
    if [ "$PURGE" = 1 ]; then /usr/local/sbin/toutwaf-agent uninstall --purge >/dev/null 2>&1 || true; else /usr/local/sbin/toutwaf-agent uninstall >/dev/null 2>&1 || true; fi
    rm -f "$CONF_DIR/agent-by-installer"
  fi
  for a in toutwaf toutwaf_vpn toutwaf_agent; do pfctl -a "$a" -F all >/dev/null 2>&1 || true; done
  pf_remove_blocks "$(p /etc/pf.conf)"
  if [ -z "$ROOT" ] && pfctl -s info 2>/dev/null | grep -q 'Status: Enabled'; then pfctl -f /etc/pf.conf >/dev/null 2>&1 || true; fi
  for f in toutwaf_dp toutwaf_cp toutwaf_helpers; do rm -f "$(p "/usr/local/etc/rc.d/$f")"; done
  for b in toutwafctl toutwaf-cp toutwaf-dp toutwaf-upgrade toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-patch toutwaf-install toutwaf-helperd; do
    rm -f "$(p "$BIN_DIR/$b")" "$(p "$BIN_DIR/$b.prev")" "$(p "/usr/local/bin/$b")"
  done
  rm -f "$(p /usr/local/etc/newsyslog.conf.d/toutwaf.conf)"
  if [ -f "$(p /usr/local/etc/devd/toutwaf.conf)" ]; then
    rm -f "$(p /usr/local/etc/devd/toutwaf.conf)" "$(p /var/run/toutwaf-ifnet)"
    if [ -z "$ROOT" ]; then service devd restart >/dev/null 2>&1 || true; fi
  fi
  if [ -f "$(p /etc/sysctl.conf)" ] && grep -q '^# BEGIN toutwaf-portacl' "$(p /etc/sysctl.conf)"; then
    awk '/^# BEGIN toutwaf-portacl/{skip=1} !skip{print} /^# END toutwaf-portacl/{skip=0}' "$(p /etc/sysctl.conf)" >"$(p /etc/sysctl.conf).toutwaf.tmp" && mv -f "$(p /etc/sysctl.conf).toutwaf.tmp" "$(p /etc/sysctl.conf)"
    if [ -z "$ROOT" ]; then sysctl security.mac.portacl.rules= net.inet.ip.portrange.reservedhigh=1023 >/dev/null 2>&1 || true; fi
    sysrc kld_list-=mac_portacl >/dev/null 2>&1 || true
  fi
  sysrc -x toutwaf_home >/dev/null 2>&1 || true
  left=""
  for c in "$(p /usr/local/etc/wireguard)"/*.conf; do [ -f "$c" ] && left="$left $(basename "$c" .conf)"; done
  [ -z "$left" ] || say "$(t m_left_tunnels "${left# }")"
  rm -rf "$(p /var/lib/toutwaf-fw)" "$(p /var/lib/toutwaf-vpn)" "$(p /var/db/toutwaf-vpn)" "$(p /var/db/toutwaf-patch)" "$(p /var/run/toutwaf)"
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

PKGETC="$(p /usr/local/etc/pkg)"
URL="${REPO_BASE%/}/$MAJOR/$ARCH"
repo_next() {
  case "$REPO_BASE" in */main) ;; *) return 0;; esac
  _n="${REPO_BASE%/main}/k2"
  fetch -q -T "$TIMEOUT" -o "$TMP/next.pub" "$_n/keys/toutwaf-pkg.pub" 2>/dev/null || return 0
  [ "$(sha256 -q "$TMP/next.pub")" = "$REPO_NEXT_FPR" ] || return 0
  fetch -q -T "$TIMEOUT" -o /dev/null "$_n/$MAJOR/$ARCH/meta.conf" 2>/dev/null || return 0
  REPO_BASE="$_n"; REPO_FPR="$REPO_NEXT_FPR"; URL="$_n/$MAJOR/$ARCH"; FPR_FILE=toutwaf-k2
}
setup_pkg_sources() {
  case "$MAJOR:$ARCH" in 14:amd64|15:amd64|14:aarch64|15:aarch64) ;; *) say "$(t m_abi_unmirrored "$ABI")"; MIRROR=0;; esac
  if [ "$MIRROR" = 0 ]; then say "$(t m_mirror_off)"; return 0; fi
  reach=0
  [ "$DRY" = 1 ] || repo_next
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_probe "$URL" "${TIMEOUT}")"; reach=1
  elif fetch -q -T "$TIMEOUT" -o /dev/null "$URL/meta.conf" 2>/dev/null; then reach=1
  else say "$(t m_mirror_down "$URL")"; fi
  [ "$reach" = 1 ] || return 0
  act mkdir -p "$PKGETC/repos" "$PKGETC/fingerprints/toutwaf/trusted"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_repo "$PKGETC" "$URL" "$REPO_FPR")"
  else
    printf 'toutwaf: {\n  url: "%s",\n  mirror_type: "none",\n  signature_type: "fingerprints",\n  fingerprints: "/usr/local/etc/pkg/fingerprints/toutwaf",\n  priority: 10,\n  enabled: yes\n}\n' "$URL" >"$PKGETC/repos/toutwaf.conf"
    printf 'function: "sha256"\nfingerprint: "%s"\n' "$REPO_FPR" >"$PKGETC/fingerprints/toutwaf/trusted/${FPR_FILE:-toutwaf}"
  fi
  say "$(t m_mirror_ok)"
}
BIG_DIR="$(p /var/cache/toutwaf-pkg)/$MAJOR/$ARCH"
oversize_packages() {
  [ "$MIRROR" = 1 ] && [ "${reach:-0}" = 1 ] || return 0
  if [ "$DRY" = 1 ]; then say "DRY-RUN: read $URL/oversize.txt (signed), join the parts the features need in $BIG_DIR, enable it as the repository toutwaf_big"; return 0; fi
  _o="$TMP/oversize"; rm -rf "$_o"; mkdir -p "$_o"
  fetch -q -T "$TIMEOUT" -o "$_o/list" "$URL/oversize.txt" 2>/dev/null || return 0
  _why=""
  if ! fetch -q -T "$TIMEOUT" -o "$_o/list.sig" "$URL/oversize.txt.sig" 2>/dev/null || ! fetch -q -T "$TIMEOUT" -o "$_o/key.pub" "${REPO_BASE%/}/keys/toutwaf-pkg.pub" 2>/dev/null; then _why="download"
  elif [ "$(sha256 -q "$_o/key.pub")" != "$REPO_FPR" ]; then _why="key"
  elif ! sha256 -q "$_o/list" | tr -d '\n' | openssl dgst -sha256 -verify "$_o/key.pub" -signature "$_o/list.sig" >/dev/null 2>&1; then _why="signature"
  elif [ "$(sed -n 1p "$_o/list")" != "# toutwaf-oversize 1" ]; then _why="format"; fi
  if [ -n "$_why" ]; then warn "$(t m_oversize_skip "$_why")"; return 0; fi
  _any=0
  while read -r _k _path _size _sha _n _feats _name; do
    [ "$_k" = pkg ] || continue
    case "$_path" in *..*|/*|*[!A-Za-z0-9._+~/-]*|'') continue;; esac
    case "$_n$_size" in *[!0-9]*|'') continue;; esac
    _need=0
    for _f in $(printf '%s' "$_feats" | tr ',' ' '); do case ",$FEATURES," in *",$_f,"*) _need=1;; esac; done
    [ "$_need" = 1 ] || continue
    if pkg info -e "${_name%-*}" >/dev/null 2>&1; then continue; fi
    _dest="$BIG_DIR/$_path"
    if [ -f "$_dest" ] && [ "$(sha256 -q "$_dest")" = "$_sha" ]; then _any=1; continue; fi
    say "$(t m_oversize "$_name" "$_n")"
    mkdir -p "$(dirname "$_dest")"; : >"$_dest.part"; _i=0; _okp=1
    while [ "$_i" -lt "$_n" ]; do
      _pn="$_path.part$(printf '%02d' "$_i")"
      _psha="$(awk -v n="$_pn" '$1 == "part" && $2 == n {print $4}' "$_o/list")"
      if [ -n "$_psha" ] && fetch -q -T 300 -o "$_o/p" "$URL/$_pn" 2>/dev/null && [ "$(sha256 -q "$_o/p")" = "$_psha" ]; then cat "$_o/p" >>"$_dest.part"
      else _okp=0; break; fi
      rm -f "$_o/p"; _i=$((_i + 1))
    done
    if [ "$_okp" = 1 ] && [ "$(sha256 -q "$_dest.part")" = "$_sha" ] && [ "$(wc -c <"$_dest.part" | tr -d ' ')" = "$_size" ]; then mv -f "$_dest.part" "$_dest"; _any=1
    else rm -f "$_dest.part" "$_o/p"; warn "$(t m_oversize_skip "$_name")"; fi
  done <"$_o/list"
  [ "$_any" = 1 ] || return 0
  if ! fetch -q -T "$TIMEOUT" -o "$BIG_DIR/meta.conf" "$URL/big/meta.conf" 2>/dev/null || ! fetch -q -T 120 -o "$BIG_DIR/packagesite.pkg" "$URL/big/packagesite.pkg" 2>/dev/null; then
    warn "$(t m_oversize_skip "big/packagesite.pkg")"; return 0
  fi
  printf 'toutwaf_big: {\n  url: "file://%s",\n  mirror_type: "none",\n  signature_type: "fingerprints",\n  fingerprints: "/usr/local/etc/pkg/fingerprints/toutwaf",\n  priority: 10,\n  enabled: yes\n}\n' "${BIG_DIR#"$ROOT"}" >"$PKGETC/repos/toutwaf_big.conf"
}
oversize_cleanup() {
  [ "$DRY" = 1 ] && return 0
  rm -f "$PKGETC/repos/toutwaf_big.conf"; rm -rf "$(p /var/cache/toutwaf-pkg)"
}
install_packages() {
  setup_pkg_sources
  oversize_packages
  LIST=""
  for f in $(printf '%s' "$FEATURES" | tr ',' ' '); do LIST="$LIST $(pkgs_for "$f")"; done
  LIST="$(printf '%s\n' $LIST | sort -u | tr '\n' ' ')"
  say "$(t m_pkgs "$LIST")"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_bootstrap)"
  elif ! pkg -N >/dev/null 2>&1; then
    say "$(t m_pkg_bootstrap)"
    env ASSUME_ALWAYS_YES=yes pkg bootstrap -f || die "$(t m_pkg_bootstrap_fail)"
  fi
  act pkg update -f
  if [ "$DRY" = 1 ]; then say "DRY-RUN: pkg install -y $LIST"
  else
    pkg install -y $LIST || { oversize_cleanup; die "$(t m_pkg_fail)"; }
    oversize_cleanup
  fi
}
if [ "$NOPKG" = 0 ]; then
  if [ "$ACTION" = update ]; then
    ( install_packages ) || warn "$(t m_dg_pkg_upd)"
  else
    install_packages
  fi
fi
[ "$PKGONLY" = 1 ] && { say "$(t m_done)"; exit 0; }

setup_user_dirs() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_user "$SVC_USER" "$HOME_DIR" "$HOME_DIR")"; return 0; fi
  pw groupshow "$SVC_USER" >/dev/null 2>&1 || pw groupadd "$SVC_USER"
  pw usershow "$SVC_USER" >/dev/null 2>&1 || pw useradd "$SVC_USER" -g "$SVC_USER" -d "$HOME_DIR" -s /usr/sbin/nologin -c "ToutWAF"
  mkdir -p "$(p "$BIN_DIR")" "$(p "$CONF_DIR")" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")" "$(p /var/run/toutwaf)"
  chmod 0755 "$(p "$HOME_DIR")" "$(p "$BIN_DIR")"; chmod 0750 "$(p "$CONF_DIR")" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")"
  chown "root:$SVC_USER" "$(p "$CONF_DIR")" 2>/dev/null || true
  chown "$SVC_USER:$SVC_USER" "$(p "$DATA_DIR")" "$(p "$LOG_DIR")" "$(p /var/run/toutwaf)" 2>/dev/null || true
  for d in /var/lib/toutwaf-fw /var/lib/toutwaf-vpn /var/db/toutwaf-vpn; do mkdir -p "$(p "$d")"; chmod 0700 "$(p "$d")"; done
  info "$(t m_user_dirs "$HOME_DIR")"
}
setup_user_dirs

KT_DOMAIN='toutwaf-keys-v1'
KT_NL='
'
KT_KEYS=""; KT_REVOKED=""; KT_SERIAL=0; KT_CHAIN=""; KT_SIGNER=""; KT_WHY=""; KT_PINNED=""
kt_say() ( IFS=' '; if type kt_log >/dev/null 2>&1; then kt_log "$*"; fi; return 0; )
kt_b64d() { tr -d '[:space:]' | { if command -v base64 >/dev/null 2>&1; then base64 -d; else openssl base64 -d -A; fi; }; }
kt_b64e() { if command -v base64 >/dev/null 2>&1; then base64 | tr -d '\n'; else openssl base64 -A; fi; }
kt_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then shasum -a 256 | cut -d' ' -f1
  elif command -v sha256 >/dev/null 2>&1; then sha256 -q
  else openssl dgst -sha256 -r | cut -d' ' -f1; fi
}
kt_id() { printf '%s' "$1" | kt_b64d 2>/dev/null | kt_sha256 | cut -c1-16; }
kt_norm() {
  _kt_raw="$1"; _kt_b=""
  if [ -f "$_kt_raw" ]; then _kt_raw="$(cat "$_kt_raw" 2>/dev/null)"; fi
  case "$_kt_raw" in
    *"BEGIN PUBLIC KEY"*) _kt_b="$(printf '%s\n' "$_kt_raw" | sed '/-----/d' | kt_b64d 2>/dev/null | tail -c 32 | kt_b64e)";;
    *) _kt_b="$(printf '%s' "$_kt_raw" | tr -d '[:space:]')";;
  esac
  case "$_kt_b" in ????????????????????????????????????????????) if [ "$(printf '%s' "$_kt_b" | kt_b64d 2>/dev/null | wc -c | tr -d ' ')" = 32 ]; then printf '%s' "$_kt_b"; fi;; esac
  return 0
}
kt_reset() { KT_KEYS="$KT_BUILTIN"; KT_REVOKED=""; KT_SERIAL=0; KT_CHAIN=""; }
kt_effective() {
  _kt_k=""; _kt_id=""
  if [ -n "$KT_PINNED" ]; then printf '%s\n' "$KT_PINNED"; return 0; fi
  { printf '%s\n' "$KT_KEYS"; if [ -n "$KT_EXTRA" ]; then kt_norm "$KT_EXTRA"; printf '\n'; fi; } | while IFS= read -r _kt_k; do
    [ -n "$_kt_k" ] || continue
    _kt_id="$(kt_id "$_kt_k")"
    case " $KT_REVOKED " in *" $_kt_id "*) continue;; esac
    printf '%s\n' "$_kt_k"
  done | awk 'NF && !seen[$0]++'
  printf '%s\n' "$KT_RECOVERY"
}
kt_ids() { kt_effective | awk '!seen[$0]++' | while IFS= read -r _kt_i; do kt_id "$_kt_i"; done | sort -u | tr '\n' ' '; }
kt_declared() { awk -v sec="$2" '/^"keys": \[$/ {s="keys"; next} /^"revoked": \[$/ {s="revoked"; next} /^\],?$/ {s=""; next} s==sec {print}' "$1"; }
kt_step() {
  _kt_doc="$1"; _kt_sig="$2"; _kt_msg="$KT_TMP/kt-msg"; _kt_serial=""; _kt_k=""; _kt_id=""; _kt_pub=""; _kt_ok=0; _kt_rc=""; _kt_line=""; _kt_newkeys=""; _kt_newrev="$KT_REVOKED"; _kt_signer=""; _kt_recid=""
  KT_WHY=""
  if [ ! -s "$_kt_doc" ] || [ "$(wc -c <"$_kt_doc" | tr -d ' ')" -gt 65536 ]; then KT_WHY="the declaration is empty or too large"; return 1; fi
  if ! grep -q '^"type": "toutwaf-keys",$' "$_kt_doc" || ! grep -q '^"version": 1,$' "$_kt_doc"; then KT_WHY="not a toutwaf-keys declaration of version 1"; return 1; fi
  _kt_serial="$(sed -n 's/^"serial": \([0-9]\{1,15\}\),$/\1/p' "$_kt_doc" | head -n1)"
  if [ -z "$_kt_serial" ] || [ "$_kt_serial" -lt 1 ]; then KT_WHY="the declaration has no serial"; return 1; fi
  { printf '%s\n' "$KT_DOMAIN"; cat "$_kt_doc"; } >"$_kt_msg"
  kt_effective >"$KT_TMP/kt-eff"
  while IFS= read -r _kt_k; do
    [ -n "$_kt_k" ] || continue
    _kt_rc=0; kt_vrf "$_kt_k" "$_kt_msg" "$_kt_sig" || _kt_rc=$?
    if [ "$_kt_rc" = 0 ]; then _kt_ok=1; _kt_signer="$(kt_id "$_kt_k")"; break; fi
  done <"$KT_TMP/kt-eff"
  if [ "$_kt_ok" != 1 ]; then KT_WHY="the declaration is not signed by a key this installation trusts"; return 1; fi
  if [ "$_kt_serial" -le "$KT_SERIAL" ]; then KT_WHY="the declaration $_kt_serial is not newer than the one in force ($KT_SERIAL)"; return 1; fi
  _kt_recid="$(kt_id "$KT_RECOVERY")"
  kt_declared "$_kt_doc" keys >"$KT_TMP/kt-l"
  while IFS= read -r _kt_line; do
    [ -n "$_kt_line" ] || continue
    _kt_id="$(printf '%s\n' "$_kt_line" | sed -n 's/^{"id":"\([0-9a-f]\{16\}\)".*$/\1/p')"
    _kt_pub="$(printf '%s\n' "$_kt_line" | sed -n 's/.*"pub":"\([A-Za-z0-9+\/=]\{44\}\)".*/\1/p')"
    if [ -z "$_kt_id" ] || [ -z "$_kt_pub" ] || [ "$(kt_id "$_kt_pub")" != "$_kt_id" ]; then KT_WHY="a key of the declaration does not match its id"; return 1; fi
    _kt_newkeys="$_kt_newkeys$_kt_pub$KT_NL"
  done <"$KT_TMP/kt-l"
  if [ -z "$_kt_newkeys" ]; then KT_WHY="the declaration lists no key"; return 1; fi
  kt_declared "$_kt_doc" revoked >"$KT_TMP/kt-l"
  while IFS= read -r _kt_line; do
    [ -n "$_kt_line" ] || continue
    _kt_id="$(printf '%s\n' "$_kt_line" | sed -n 's/^{"id":"\([0-9a-f]\{16\}\)".*$/\1/p')"
    if [ -z "$_kt_id" ]; then KT_WHY="a revoked key has no valid id"; return 1; fi
    if [ "$_kt_id" = "$_kt_recid" ]; then KT_WHY="a declaration cannot revoke the recovery key"; return 1; fi
    _kt_newrev="$_kt_newrev $_kt_id"
  done <"$KT_TMP/kt-l"
  printf '%s' "$_kt_newkeys" >"$KT_TMP/kt-l"
  while IFS= read -r _kt_k; do
    [ -n "$_kt_k" ] || continue
    case " $_kt_newrev " in *" $(kt_id "$_kt_k") "*) KT_WHY="a key is both valid and revoked"; return 1;; esac
  done <"$KT_TMP/kt-l"
  if [ "$(printf '%s' "$KT_CHAIN" | grep -c .)" -ge 100 ]; then KT_WHY="the chain of declarations is too long: use the recovery procedure"; return 1; fi
  KT_KEYS="${_kt_newkeys%"$KT_NL"}"; KT_REVOKED="$_kt_newrev"; KT_SERIAL="$_kt_serial"; KT_SIGNER="$_kt_signer"
  KT_CHAIN="$KT_CHAIN$(kt_b64e <"$_kt_doc") $(tr -d '[:space:]' <"$_kt_sig")$KT_NL"
  return 0
}
kt_replay() {
  _kt_f="$1"; _kt_l=""; _kt_d=""; _kt_s=""; _kt_sv=""
  kt_reset
  if ! grep -q '"version":1' "$_kt_f" 2>/dev/null; then KT_WHY="not a trusted-keys file"; return 1; fi
  grep -o '"doc":"[^"]*","sig":"[^"]*"' "$_kt_f" >"$KT_TMP/kt-links" || true
  while IFS= read -r _kt_l; do
    [ -n "$_kt_l" ] || continue
    _kt_d="${_kt_l#\"doc\":\"}"; _kt_d="${_kt_d%%\"*}"
    _kt_s="${_kt_l##*\"sig\":\"}"; _kt_s="${_kt_s%\"}"
    if ! { printf '%s' "$_kt_d" | kt_b64d >"$KT_TMP/kt-d" 2>/dev/null && printf '%s\n' "$_kt_s" >"$KT_TMP/kt-s"; }; then KT_WHY="a link is not base64"; return 1; fi
    kt_step "$KT_TMP/kt-d" "$KT_TMP/kt-s" || return 1
  done <"$KT_TMP/kt-links"
  _kt_sv="$(sed -n 's/.*"serial":\([0-9]\{1,15\}\).*/\1/p' "$_kt_f" | head -n1)"
  if [ "${_kt_sv:-0}" != "$KT_SERIAL" ]; then KT_WHY="the serial does not match the chain"; return 1; fi
  return 0
}
kt_load() {
  _kt_f=""; _kt_bs=0; _kt_bk=""; _kt_br=""; _kt_bc=""; _kt_any=0; _kt_pin=""
  KT_PINNED=""
  if [ -n "${KT_PIN:-}" ]; then
    _kt_pin="$(kt_norm "$KT_PIN")"; KT_PINNED="${_kt_pin:-!}"
    kt_reset; return 0
  fi
  kt_reset
  printf '%s\n' "${KT_STATE_FILES:-}" >"$KT_TMP/kt-sf"
  while IFS= read -r _kt_f; do
    [ -n "$_kt_f" ] && [ -r "$_kt_f" ] || continue
    if kt_replay "$_kt_f"; then
      if [ "$KT_SERIAL" -gt "$_kt_bs" ]; then _kt_bs="$KT_SERIAL"; _kt_bk="$KT_KEYS"; _kt_br="$KT_REVOKED"; _kt_bc="$KT_CHAIN"; _kt_any=1; fi
    else
      kt_say "trusted keys: $_kt_f ignored: $KT_WHY"
    fi
  done <"$KT_TMP/kt-sf"
  kt_reset
  if [ "$_kt_any" = 1 ]; then KT_KEYS="$_kt_bk"; KT_REVOKED="$_kt_br"; KT_SERIAL="$_kt_bs"; KT_CHAIN="$_kt_bc"; fi
  return 0
}
kt_save() {
  _kt_f=""; _kt_d=""; _kt_tmp=""; _kt_l=""; _kt_first=1
  if [ -n "${KT_NOSAVE:-}" ]; then return 0; fi
  printf '%s\n' "${KT_STATE_FILES:-}" >"$KT_TMP/kt-sf"
  printf '%s' "$KT_CHAIN" >"$KT_TMP/kt-chain"
  while IFS= read -r _kt_f; do
    [ -n "$_kt_f" ] || continue
    _kt_d="$(dirname "$_kt_f")"; mkdir -p "$_kt_d" 2>/dev/null || continue
    _kt_tmp="$(mktemp "$_kt_d/.trusted-keys-XXXXXX" 2>/dev/null)" || continue
    _kt_first=1
    {
      printf '{"version":1,"serial":%s,"chain":[' "$KT_SERIAL"
      while IFS= read -r _kt_l; do
        [ -n "$_kt_l" ] || continue
        if [ "$_kt_first" != 1 ]; then printf ','; fi
        _kt_first=0
        printf '{"doc":"%s","sig":"%s"}' "${_kt_l%% *}" "${_kt_l##* }"
      done <"$KT_TMP/kt-chain"
      printf ']}\n'
    } >"$_kt_tmp" 2>/dev/null && chmod 600 "$_kt_tmp" 2>/dev/null && mv -f "$_kt_tmp" "$_kt_f" 2>/dev/null && return 0
    rm -f "$_kt_tmp" 2>/dev/null
  done <"$KT_TMP/kt-sf"
  return 1
}
kt_refresh() {
  _kt_base="${1%/}"; _kt_d="$KT_TMP/kt-keys.json"; _kt_s="$KT_TMP/kt-keys.json.sig"
  [ -z "$KT_PINNED" ] || return 0
  rm -f "$_kt_d" "$_kt_s"
  kt_get "$_kt_base/keys.json" "$_kt_d" && kt_get "$_kt_base/keys.json.sig" "$_kt_s" || return 0
  if [ "$KT_SERIAL" -gt 0 ] && [ "$(kt_b64e <"$_kt_d")" = "$(printf '%s' "$KT_CHAIN" | grep . | tail -n1 | cut -d' ' -f1)" ]; then return 0; fi
  if kt_step "$_kt_d" "$_kt_s"; then
    kt_say "key declaration $KT_SERIAL adopted (signed by $KT_SIGNER): the trusted keys are now $(kt_ids)"
    kt_save || kt_say "WARNING the new keys could not be written to disk: they apply to this run only"
    return 0
  fi
  kt_say "key declaration ignored: $KT_WHY"
  return 1
}
kt_verify_file() {
  _kt_k=""; _kt_rc=""; _kt_seen2=0
  KT_SIGNER=""
  kt_effective >"$KT_TMP/kt-eff"
  while IFS= read -r _kt_k; do
    [ -n "$_kt_k" ] || continue
    _kt_rc=0; kt_vrf "$_kt_k" "$1" "$2" || _kt_rc=$?
    if [ "$_kt_rc" = 0 ]; then KT_SIGNER="$(kt_id "$_kt_k")"; return 0; fi
    [ "$_kt_rc" != 2 ] || _kt_seen2=1
  done <"$KT_TMP/kt-eff"
  if [ "$_kt_seen2" = 1 ]; then return 2; fi
  return 1
}
kt_current() {
  _kt_l=""
  _kt_l="$(printf '%s' "$KT_CHAIN" | grep . | tail -n1)"
  [ -n "$_kt_l" ] || return 0
  printf '%s' "${_kt_l%% *}" | kt_b64d >"$1/keys.json" 2>/dev/null && printf '%s\n' "${_kt_l##* }" >"$1/keys.json.sig"
}

KT_BUILTIN="$RELEASE_PUBKEY_DEFAULT"; KT_RECOVERY="$RELEASE_RECOVERY_PUBKEY"; KT_NOSAVE=""
kt_log() ( IFS=' '; info "$*"; )
kt_get() { dl "$1" "$2" 2>/dev/null; }
kt_vrf() {
  tr -d '[:space:]' <"$3" | openssl base64 -d -A >"$TMP/kt-sig.bin" 2>/dev/null || return 1
  { printf '\060\052\060\005\006\003\053\145\160\003\041\000'; printf '%s' "$1" | tr -d '[:space:]' | openssl base64 -d -A; } >"$TMP/kt-key.der" 2>/dev/null || return 1
  openssl pkeyutl -verify -pubin -inkey "$TMP/kt-key.der" -keyform DER -rawin -in "$2" -sigfile "$TMP/kt-sig.bin" >/dev/null 2>&1 </dev/null
}
verify_signature() {
  [ -f "$2" ] || die "$(t m_sig_missing)"
  openssl version >/dev/null 2>&1 || die "$(t m_sig_tool)"
  KT_TMP="$TMP"; KT_PIN="${TOUTWAF_RELEASE_PUBKEY:-}"; KT_EXTRA=""; KT_STATE_FILES="$(p "$CONF_DIR/trusted-keys.json")"
  [ ! -r "$(p "$CONF_DIR/release.pub")" ] || KT_EXTRA="$(p "$CONF_DIR/release.pub")"
  KT_NOSAVE=""; [ "$DRY" = 0 ] || KT_NOSAVE=1
  kt_load
  kt_refresh "$(release_base)" || true
  _vrc=0; kt_verify_file "$1" "$2" || _vrc=$?
  [ "$_vrc" = 0 ] || die "$(t m_sig_bad)"
  info "$(t m_sig_ok "$KT_SIGNER")"
}
channel_branch() { if [ "${CHANNEL:-$DEFAULT_CHANNEL}" = dev ]; then echo dev; else echo main; fi; }
release_base() { printf '%s' "${BASE_URL:-$SRC_ROOT/$(channel_branch)}"; }
SRC_ROOT="$SRC_PRIMARY"; flat=""; CH_VERSION=""; CH_BUILD=""
fetch_channel() {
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
ch_yanked() { printf '%s' "$flat" | sed -n 's/.*"yanked"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' | grep -qF "\"$1\""; }
ver_canon() { printf '%s' "$1" | sed 's/^\([0-9]*\.[0-9]*\.[0-9]*\)\.0$/\1/; s/^\([0-9]*\.[0-9]*\.[0-9]*\)\.0-/\1-/'; }
ch_asset_sha() { printf '%s' "$flat" | grep -o '{[^{}]*}' | grep -F '"name"' | grep -F "\"$1\"" | head -n1 | sed -n 's/.*"sha256"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F]*\)".*/\1/p' | tr 'A-F' 'a-f'; }

SRC_DIR=""; RESOLVED_VERSION=""
ver_older() {
  awk -v a="$1" -v b="$2" 'function cmp(x, y,   i, p, q, cx, cy, px, py, n, m, nx, ny) {
      i = index(x, "-"); cx = i ? substr(x, 1, i - 1) : x; px = i ? substr(x, i + 1) : ""
      i = index(y, "-"); cy = i ? substr(y, 1, i - 1) : y; py = i ? substr(y, i + 1) : ""
      split(cx, p, "."); split(cy, q, ".")
      for (i = 1; i <= 4; i++) { if (p[i] + 0 < q[i] + 0) return -1; if (p[i] + 0 > q[i] + 0) return 1 }
      if (px == py) return 0
      if (px == "") return 1
      if (py == "") return -1
      n = split(px, p, "."); m = split(py, q, ".")
      for (i = 1; i <= n && i <= m; i++) {
        nx = p[i] ~ /^[0-9]+$/; ny = q[i] ~ /^[0-9]+$/
        if (nx && ny) { if (p[i] + 0 != q[i] + 0) return p[i] + 0 < q[i] + 0 ? -1 : 1 }
        else if (nx != ny) return nx ? -1 : 1
        else if (p[i] "" != q[i] "") return p[i] "" < q[i] "" ? -1 : 1
      }
      return n < m ? -1 : (n > m ? 1 : 0)
    }
    BEGIN { exit cmp(a, b) < 0 ? 0 : 1 }'
}
is_version() { printf '%s' "$1" | grep -Eq '^[0-9]+(\.[0-9]+){2,3}(-[0-9A-Za-z.-]+)?$'; }
current_version() {
  _cv=""
  [ ! -x "$(p "$BIN_DIR/toutwaf-cp")" ] || _cv="$("$(p "$BIN_DIR/toutwaf-cp")" version 2>/dev/null | awk 'NR==1{print $2}')"
  if [ -z "$_cv" ] && [ -x "$(p "$BIN_DIR/toutwaf-dp")" ]; then _cv="$("$(p "$BIN_DIR/toutwaf-dp")" --version 2>/dev/null | awk 'NR==1{print $2}')"; fi
  printf '%s' "$_cv"
}
refuse_downgrade() {
  [ "$ACTION" = update ] && [ "$FORCE" = 0 ] || return 0
  _cur="$(current_version)"
  is_version "$_cur" && ver_older "$RESOLVED_VERSION" "$_cur" || return 0
  die "$(t m_downgrade "$RESOLVED_VERSION" "$_cur")"
}
check_archive_version() {
  [ -f "$SRC_DIR/VERSION" ] || return 0
  _av="$(head -n1 "$SRC_DIR/VERSION" | tr -d ' \t\r\n')"
  if is_version "$_av" && ! ver_older "$_av" "$RESOLVED_VERSION" && ! ver_older "$RESOLVED_VERSION" "$_av"; then return 0; fi
  die "$(t m_archive_ver "$_av" "$RESOLVED_VERSION")"
}
obtain_release() {
  if [ -n "$TARBALL" ]; then
    [ -f "$TARBALL" ] || die "$(t m_bad_value --tarball "$TARBALL")"
    tb="$TARBALL"; RESOLVED_VERSION="${WANT_VERSION:-local}"
    warn "$(t m_dg_tarball_nosig)"
  else
    [ "$DRY" = 0 ] || { say "DRY-RUN: $(t m_dg_dry_download "$ARCHN")"; return 0; }
    [ "$ARCHN" != arm64 ] || die "$(t m_arm64)"
    fetch_channel
    RESOLVED_VERSION="${WANT_VERSION:-$CH_VERSION}"
    is_version "$RESOLVED_VERSION" || die "$(t m_bad_value --version "$RESOLVED_VERSION")"
    if [ "$FORCE" = 0 ] && ch_yanked "$(ver_canon "$RESOLVED_VERSION")"; then die "$(t m_yanked "$RESOLVED_VERSION")"; fi
    refuse_downgrade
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
  [ -n "$TARBALL" ] || check_archive_version
}
same_file() { cmp -s "$1" "$2"; }
install_binary() {
  _name="$1"; _src="$SRC_DIR/bin/$_name"; _dst="$(p "$BIN_DIR/$_name")"
  [ -e "$_src" ] || die "$(t m_dg_rel_missing "$_name")"
  if [ -x "$_dst" ] && same_file "$_src" "$_dst"; then info "$(t m_uptodate "$_name")"; return 1; fi
  [ ! -x "$_dst" ] || { cp -p "$_dst" "$_dst.prev" && SWAPPED="$SWAPPED $_name"; }
  install -m 0755 "$_src" "$_dst.new" && mv -f "$_dst.new" "$_dst" || die "$(t m_dg_install_fail "$_dst")"
  info "$(t m_installed "$_dst")"
}
CHANGED_BINS=0; SWAPPED=""
install_release() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_bins "$BIN_DIR" "$DATA_DIR")"; return 0; fi
  for b in toutwaf-cp toutwaf-dp; do
    case "$COMPONENT:$b" in cp:toutwaf-dp|dp:toutwaf-cp) continue;; esac
    if install_binary "$b"; then CHANGED_BINS=1; fi
  done
  if [ "$COMPONENT" != dp ]; then
    if [ ! -x "$(p "$BIN_DIR/toutwafctl")" ] || ! same_file "$SRC_DIR/bin/toutwaf-cp" "$(p "$BIN_DIR/toutwafctl")"; then
      [ ! -x "$(p "$BIN_DIR/toutwafctl")" ] || { cp -p "$(p "$BIN_DIR/toutwafctl")" "$(p "$BIN_DIR/toutwafctl.prev")" && SWAPPED="$SWAPPED toutwafctl"; }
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

install_helpers() {
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_helpers "$BIN_DIR")"; return 0; fi
  emit_helpers "$TMP/helpers"
  mkdir -p "$(p /usr/local/bin)"
  for f in toutwaf-fw toutwaf-vpn toutwaf-jobs toutwaf-time toutwaf-upgrade toutwaf-patch toutwaf-helperd; do
    install -m 0755 "$TMP/helpers/$f" "$(p "$BIN_DIR/$f.new")" && mv -f "$(p "$BIN_DIR/$f.new")" "$(p "$BIN_DIR/$f")"
    ln -sfn "$BIN_DIR/$f" "$(p "/usr/local/bin/$f")"
  done
  if [ -f "$0" ] && [ "$(basename "$0")" != sh ]; then
    if cmp -s "$0" "$(p "$BIN_DIR/toutwaf-install")"; then :
    else install -m 0755 "$0" "$(p "$BIN_DIR/toutwaf-install.new")" && mv -f "$(p "$BIN_DIR/toutwaf-install.new")" "$(p "$BIN_DIR/toutwaf-install")"; fi
  elif dl "$(release_base)/install-freebsd.sh" "$TMP/self.sh" 2>/dev/null; then
    install -m 0755 "$TMP/self.sh" "$(p "$BIN_DIR/toutwaf-install")"
  else
    warn "$(t m_dg_keep_installer)"
  fi
  if [ -f "$(p "$BIN_DIR/toutwaf-install")" ]; then ln -sfn "$BIN_DIR/toutwaf-install" "$(p /usr/local/bin/toutwaf-install)"; fi
  mkdir -p "$(p /usr/local/etc/rc.d)" "$(p /usr/local/etc/newsyslog.conf.d)"
  emit_rc "$TMP/rc"
  for f in toutwaf_cp toutwaf_dp toutwaf_helpers; do install -m 0755 "$TMP/rc/$f" "$(p "/usr/local/etc/rc.d/$f")"; done
  cat >"$(p /usr/local/etc/newsyslog.conf.d/toutwaf.conf)" <<EOF
$LOG_DIR/toutwaf-cp.log                $SVC_USER:$SVC_USER 640  7     10240 *     JC
$LOG_DIR/toutwaf-dp.log                $SVC_USER:$SVC_USER 640  7     10240 *     JC
/var/log/toutwaf-helpers.log                            640  7     10240 *     JC
EOF
  setup_devd
  info "$(t m_helpers)"
}
setup_devd() {
  f="$(p /usr/local/etc/devd/toutwaf.conf)"
  mkdir -p "$(dirname "$f")"
  printf '%s\n' '# Written by toutwaf-install: an interface that appears or disappears wakes toutwaf_helpers (the pf rules follow the addresses of the machine); link events are left to dhclient.' \
    'notify 100 {' '	match "system"	"IFNET";' '	match "type"	"(ATTACH|DETACH)";' '	action "/usr/bin/touch /var/run/toutwaf-ifnet";' '};' >"$f.new"
  if cmp -s "$f.new" "$f"; then rm -f "$f.new"; return 0; fi
  mv -f "$f.new" "$f"
  if [ -z "$ROOT" ]; then service devd restart >/dev/null 2>&1 || true; fi
}
setup_portacl() {
  if [ "$NOPORTACL" = 1 ] || [ "$COMPONENT" = cp ]; then return 0; fi
  rules=""
  uid="$(id -u "$SVC_USER" 2>/dev/null || echo 0)"
  if [ "$uid" = 0 ] && [ "$DRY" = 0 ]; then return 0; fi
  for pt in "$HTTP_PORT" "$HTTPS_PORT"; do
    if [ "$pt" -lt 1024 ]; then rules="$rules${rules:+,}uid:$uid:tcp:$pt"; fi
  done
  if [ "$HTTPS_PORT" -lt 1024 ]; then rules="$rules,uid:$uid:udp:$HTTPS_PORT"; fi
  [ -n "$rules" ] || return 0
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_portacl)"; return 0; fi
  f="$(p /etc/sysctl.conf)"; touch "$f"
  awk '/^# BEGIN toutwaf-portacl/{skip=1} !skip{print} /^# END toutwaf-portacl/{skip=0}' "$f" >"$f.toutwaf.tmp"
  { cat "$f.toutwaf.tmp"; printf '# BEGIN toutwaf-portacl (written by toutwaf-install: the data plane may listen on its ports without being root)\nnet.inet.ip.portrange.reservedlow=0\nnet.inet.ip.portrange.reservedhigh=0\nsecurity.mac.portacl.port_high=1023\nsecurity.mac.portacl.suser_exempt=1\nsecurity.mac.portacl.rules=%s\n# END toutwaf-portacl\n' "$rules"; } >"$f.toutwaf.new"
  rm -f "$f.toutwaf.tmp"; mv -f "$f.toutwaf.new" "$f"
  sysrc kld_list+=mac_portacl >/dev/null 2>&1 || true
  kldstat -q -m mac_portacl 2>/dev/null || kldload mac_portacl 2>/dev/null || warn "$(t m_dg_portacl_fail)"
  sysctl net.inet.ip.portrange.reservedlow=0 net.inet.ip.portrange.reservedhigh=0 security.mac.portacl.port_high=1023 security.mac.portacl.suser_exempt=1 "security.mac.portacl.rules=$rules" >/dev/null 2>&1 || true
}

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
pf_merge() {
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
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_pf)"; return 0; fi
  [ -f "$conf" ] || touch "$conf"
  pf_merge "$conf" >"$TMP/pf.conf.new"
  if cmp -s "$conf" "$TMP/pf.conf.new"; then info "$(t m_pf_same /etc/pf.conf)"; else
    if [ -z "$ROOT" ]; then
      kldstat -q -m pf 2>/dev/null || kldload pf 2>/dev/null || true
      if ! out="$(pfctl -n -f "$TMP/pf.conf.new" 2>&1)"; then warn "$(t m_pf_bad /etc/pf.conf "$(printf '%s' "$out" | head -n1)")"; return 0; fi
    fi
    bak="$conf.toutwaf-save"; [ -e "$bak" ] || cp -p "$conf" "$bak" 2>/dev/null || true
    cp "$TMP/pf.conf.new" "$conf"
    info "$(t m_pf /etc/pf.conf "$bak")"
    if [ -z "$ROOT" ] && pfctl -s info 2>/dev/null | grep -q 'Status: Enabled'; then pfctl -f /etc/pf.conf >/dev/null 2>&1 || warn "$(t m_pf_bad /etc/pf.conf "pfctl -f")"; fi
  fi
  case ",$FEATURES," in *,firewall,*) sysrc pf_enable=YES >/dev/null 2>&1 || true;; esac
}

v6only() { [ "$(sysctl -n net.inet6.ip6.v6only 2>/dev/null || echo 1)" = 1 ]; }
dp_config() {
  dest="$(p "$CONF_DIR/toutwaf-dp.yaml")"
  [ "$DRY" = 0 ] || return 0
  if v6only; then lh="[\"0.0.0.0:$HTTP_PORT\", \"[::]:$HTTP_PORT\"]"; ls="[\"0.0.0.0:$HTTPS_PORT\", \"[::]:$HTTPS_PORT\"]"; else lh="[\"[::]:$HTTP_PORT\"]"; ls="[\"[::]:$HTTPS_PORT\"]"; fi
  {
    cat <<EOF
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
data_dir: $DATA_DIR
public_url: https://$pubhost:$CP_PORT
listen:
  console: ":$CP_PORT"
  dp: ":9444"
dataplane:
  inspect_url: http://127.0.0.1:9101/debug/inspect
  http_port: $HTTP_PORT
  https_port: $HTTPS_PORT
EOF
  cat <<EOF | write_if_absent "$(p "$CONF_DIR/cp.env")" 0640 "root:$SVC_USER"
TOUTWAF_CP_ARGS="--config $CONF_DIR/toutwaf-cp.yaml"
EOF
}
BS_PATH=""; BS_USER=""; BS_PASS=""; BS_SETUP=""; JSON=""
bootstrap_console() {
  if [ "$COMPONENT" = dp ] || [ "$DRY" = 1 ]; then return 0; fi
  keep=""; out=""
  cpbin="$(p "$BIN_DIR/toutwaf-cp")"
  if "$cpbin" bootstrap --print-links --no-lookup --json --data "$(p "$DATA_DIR")" --config "$(p "$CONF_DIR/toutwaf-cp.yaml")" 2>>"$TMP/install.log" </dev/null | grep -q '"panel_path"'; then keep="--keep-token"; fi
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

service_list() {
  l="toutwaf_helpers"
  case "$COMPONENT" in all) l="toutwaf_cp toutwaf_dp $l";; cp) l="toutwaf_cp $l";; dp) l="toutwaf_dp $l";; esac
  printf '%s' "$l"
}
start_services() {
  l="$(service_list)"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_services "$l")"; return 0; fi
  for s in $l; do sysrc "${s}_enable=YES" >/dev/null; done
  sysrc "toutwaf_home=$HOME_DIR" >/dev/null 2>&1 || true
  if [ "$NOSTART" = 1 ]; then say "$(t m_nostart)"; return 0; fi
  for s in $l; do service "$s" restart >/dev/null 2>&1 || service "$s" start || warn "$(t m_dg_svc_fail "$s" "$LOG_DIR")"; done
  say "$(t m_started "$l")"
}
healthy_once() {
  case "$COMPONENT" in
    all) service toutwaf_cp onestatus >/dev/null 2>&1 && fetch -q -T 5 -o /dev/null "http://127.0.0.1:9101/healthz" 2>/dev/null;;
    dp) fetch -q -T 5 -o /dev/null "http://127.0.0.1:9101/healthz" 2>/dev/null;;
    *) service toutwaf_cp onestatus >/dev/null 2>&1;;
  esac
}
healthy() {
  _w="${TOUTWAF_FBSD_HEALTH_WAIT:-60}"; _i=0
  while :; do
    healthy_once && return 0
    [ "$_i" -lt "$_w" ] || return 1
    sleep 2; _i=$((_i + 2))
  done
}

dp_cp_get() {
  awk -v k="$1" '/^control_plane:/{c=1;next} c&&/^[^ \t#]/{c=0} c{line=$0; sub(/[ \t]+#.*$/,"",line); if (match(line,"^[ \t]+" k ":[ \t]*")) {v=substr(line,RSTART+RLENGTH); gsub(/^["\047]|["\047]$/,"",v); print v; exit}}' "$(p "$CONF_DIR/toutwaf-dp.yaml")" 2>/dev/null || true
}
node_agent_install() {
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
  [ "$COMPONENT" = dp ] || return 0
  [ "$DRY" = 0 ] || return 0
  [ ! -x "$(p "$BIN_DIR/toutwaf-cp")" ] || return 0
  _u="$(dp_cp_get url)"
  case "$_u" in https://127.0.0.1*|https://localhost*|"https://[::1]"*) return 0;; https://*) ;; *) return 0;; esac
  if [ "$NO_AGENT" = 1 ]; then : >"$(p "$CONF_DIR/no-agent")" 2>/dev/null || true; fi
  if [ "$WITH_AGENT" = 1 ]; then rm -f "$(p "$CONF_DIR/no-agent")"; fi
  if [ -e "$(p "$CONF_DIR/no-agent")" ]; then info "$(t m_dg_agent_refused)"; return 0; fi
  if [ -x "$(p /usr/local/sbin/toutwaf-agent)" ] && [ -s "$(p /usr/local/etc/toutwaf-agent/agent.json)" ]; then info "$(t m_dg_agent_present)"; return 0; fi
  if [ -n "$ROOT" ] && [ "${TOUTWAF_AGENT_STAGING:-0}" != 1 ]; then return 0; fi
  if _why="$(node_agent_install "$_u")"; then
    say "$(t m_dg_agent_enrolled "$_why")"
  else
    warn "$(t m_dg_agent_notinstalled "${_why:-?}")"
  fi
  return 0
}

dp_lib_missing() {
  [ -f "$1" ] || return 1
  ldd "$1" 2>/dev/null | grep -q 'libutil\.so\.9.*not found'
}
ensure_compat() {
  case "$COMPONENT" in all|dp) ;; *) return 0;; esac
  [ "${MAJOR:-0}" -ge 15 ] 2>/dev/null || return 0
  _cpk="compat14x-$ARCH"
  if [ "$DRY" = 1 ]; then say "DRY-RUN: $(t m_dg_dry_compat "$_cpk")"; return 0; fi
  dp_lib_missing "$SRC_DIR/bin/toutwaf-dp" || return 0
  say "$(t m_compat_install "$_cpk")"
  if ! pkg -N >/dev/null 2>&1; then
    say "$(t m_pkg_bootstrap)"
    env ASSUME_ALWAYS_YES=yes pkg bootstrap -f || die "$(t m_compat_fail "$_cpk" "$_cpk")"
  fi
  pkg update -f >/dev/null 2>&1 || true
  pkg install -y "$_cpk" || die "$(t m_compat_fail "$_cpk" "$_cpk")"
  if dp_lib_missing "$SRC_DIR/bin/toutwaf-dp"; then die "$(t m_compat_still "$_cpk")"; fi
}

obtain_release
ensure_compat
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
      for b in $SWAPPED; do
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
if [ "$ACTION" = install ] || [ "$ACTION" = update ]; then node_agent_step; fi
if [ "$ACTION" = install ] || [ "$ACTION" = update ]; then node_agent_step; fi
say "$(t m_done)"
