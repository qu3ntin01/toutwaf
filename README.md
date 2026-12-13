<div align="center">

# ToutWAF

**Plateforme de sécurité auto-hébergée : pare-feu réseau, pare-feu applicatif web (WAF) et protection des applications et des API (WAAP), avec une console web en 10 langues.**

Pare-feu · WAF · WAAP · protection API · anti-bot · anti-DDoS · résilience multi-nœuds · reverse proxy · VPN · sauvegardes chiffrées

[Installer](#installation) · [Fonctionnalités](#fonctionnalités) · [Captures d'écran](#captures-décran) · [Architecture](#architecture) · [Premier démarrage](#premier-démarrage) · [English](README.en.md)

**Version 0.8.0** · build `ac50702cc8fc` · canal **stable** · 2026-12-13

</div>

![Tableau de bord ToutWAF](screenshots/tableau-de-bord.png)

---

## C'est quoi ToutWAF ?

ToutWAF se place **devant vos sites web et vos API** et examine chaque requête avant qu'elle n'atteigne votre application : injections SQL, XSS, exécution de commandes, robots malveillants, attaques par volume, fuites de données dans les réponses… Les requêtes saines passent, les autres sont bloquées, et chaque décision est **expliquée** dans la console avec la règle déclenchée.

ToutWAF réunit trois protections : un **pare-feu réseau** (interfaces, zones, NAT, routes, VPN) qui filtre le trafic au niveau des machines ; un **WAF** qui lit chaque requête web ; un **WAAP** qui y ajoute la protection des API (profils Observation / Équilibré / Strict, import OpenAPI), la gestion des robots et la résistance aux attaques par volume. Il ne remplace ni un pare-feu de bordure dédié ni un service anti-DDoS en amont.

Il s'installe sur **votre propre serveur** (Linux ou Windows), sans service cloud : vos données de trafic restent chez vous.

> **Canal stable.** Cette branche ne reçoit **qu'une version dont tout a été testé** : tous les systèmes, tous les paquets, de bout en bout, sans aucune fonction expérimentale. Rien d'autre n'y arrive ; seule la dernière version stable y reste. La version de développement est sur la branche [`dev`](https://github.com/qu3ntin01/toutwaf/tree/dev).

> Ce dépôt publie uniquement les **installeurs et les binaires** de ToutWAF. Il ne contient pas de code source.

## Fonctionnalités

**Protection des applications web**
- Détection des injections SQL et NoSQL, XSS, injection de commandes, inclusion de fichiers et traversée de chemins, SSRF, XXE, injection de templates, désérialisation, Log4Shell et Spring4Shell, CRLF, *request smuggling*, envois de fichiers dangereux.
- Moteur de règles compatible avec le langage ModSecurity (SecLang), niveaux de paranoïa 1 à 4, notation d'anomalie, correctifs virtuels de CVE, règles personnalisées dans un langage lisible avec éditeur visuel.
- **Mode détection d'abord, blocage ensuite** : observez ce qui serait bloqué, créez des exceptions ciblées en un clic, simulez une règle avant de l'activer, déployez progressivement (1 % / 10 % / 100 %), et revenez en arrière en un clic.

**Protection des API**
- Validation OpenAPI et GraphQL, contrôle des JWT, clés d'API et quotas, limitation de débit par consommateur, détection de fuites de données (cartes bancaires, IBAN, clés secrètes) dans les réponses.

**Robots et attaques par volume**
- Score de robot, défi JavaScript invisible (preuve de travail), CAPTCHA intégré, empreintes TLS (JA3/JA4), robots légitimes vérifiés, politique pour les robots d'IA.
- Limitation de débit multi-critères, bannissement automatique progressif, mode « je suis attaqué », protections contre les connexions lentes et les abus HTTP/2.

**Contrôle d'accès**
- Listes d'IP et de réseaux, pays et ASN, réputation d'IP, Tor/VPN/hébergeurs, restriction des zones d'administration.

**Reverse proxy**
- TLS 1.2/1.3, HTTP/2, WebSocket, répartition de charge, contrôles de santé, cache, compression, certificats automatiques (Let's Encrypt / ZeroSSL).

**Console d'administration**
- **10 langues** (français, anglais, espagnol, allemand, italien, portugais, néerlandais, russe, chinois, arabe) ; **7 thèmes**, couleur d'accent personnalisable, aspect par défaut *Aurora* (clair, accent bleu, police Plus Jakarta Sans) et menu dont les sections démarrent repliées.
- Événements en direct avec recherche, explication de chaque décision, bouton « faux positif », versions de politique avec retour arrière, rôles et droits, authentification à deux facteurs, SSO, journal d'audit, API REST.
- Accès sécurisé : lien secret, lien d'installation à usage unique, compte et mot de passe modifiables.
- **Mises à jour du produit depuis la console** : choix du canal `stable` ou `dev`, avertissement immédiat (pastille de la barre du haut, bandeau, notification) dès qu'une version est publiée (vérification toutes les 5 minutes environ), notes de version, bouton **Mettre à jour maintenant** avec progression en direct ; si la nouvelle version ne démarre pas, la précédente est restaurée automatiquement.
- **Assistant de premier lancement** que l'on peut passer, avec une aide à côté du champ URL de l'origine et une **détection de la technologie** qui montre les couches trouvées (serveur web, langage, framework, CMS…), un niveau de confiance et les indices relevés pour chaque hypothèse.

**Pare-feu réseau et VPN** (modules activés par défaut)
- Interfaces réseau (VLAN, pont, agrégat, adresse, MTU) avec essai et retour arrière automatique, conservées au redémarrage ; zones, NAT, routes statiques, DHCP et DNS, portail captif, groupes de passerelles, alias d'URL et de pays ; ouverture des ports sur ce serveur et sur tous les nœuds en un clic.
- VPN IPsec, L2TP/IPsec et SSL VPN. Ce qui a été essayé sur un vrai noyau et ce qui ne l'a pas été est détaillé dans la documentation.

**Résilience aux attaques et cluster**
- Cinq solutions indépendantes, au choix de l'administrateur, avec leurs avantages et inconvénients écrits dans la console : nœuds de réserve, délestage par le DNS, escalade en couche 7, aide volumétrique (Cloudflare uniquement), transfert du débordement entre nœuds (facultatif, éteint par défaut). Interrupteur général et « tout annuler ».
- Zones de nœuds, matrice nœuds × serveurs, secours entre zones par site ; relais borné et audité vers un serveur que seul un nœud voit.
- Page **Architecture** : la pile réseau et logicielle de votre installation, version simple ou détaillée jusqu'au site.

**Exploitation**
- **Sauvegardes chiffrées** avec copies hors site (S3 compatible, SFTP, WebDAV), rétention et test de restauration automatique.
- **Espace sauvegarde et restauration** (sauvegarde manuelle, points de restauration, restauration d'un serveur neuf avec `install.sh --restore`) : disponible uniquement quand ToutWAF Backup est activé.
- **Passerelle courrier** : mises à jour automatiques facultatives avec un accès mémorisé et chiffré ; **certificat public gratuit pour la console** avec la même clé (les empreintes épinglées restent valides) ; mises à jour des nœuds depuis la console avec suivi.
- Alertes et intégrations (SIEM, Slack, Teams, e-mail, PagerDuty…), métriques Prometheus, multi-organisations.
- **Pare-feu de l'hôte** : sous Linux, l'installeur ouvre les ports dont ToutWAF a besoin quand firewalld ou ufw est actif, et **Réglages → Pare-feu** affiche l'état de chaque port et ouvre ceux qui manquent.

## Captures d'écran

| | |
|---|---|
| ![Événements](screenshots/evenements.png) **Événements** : chaque requête, expliquée | ![Sites](screenshots/sites.png) **Sites** : protection et score par site |
| ![Règles](screenshots/regles.png) **Règles** : modes, exceptions, simulation | ![Sauvegardes](screenshots/sauvegardes.png) **Sauvegardes** : chiffrées, copies hors site |
| ![Cluster](screenshots/cluster.png) **Cluster** : vos serveurs, score de sécurité et alertes | ![Serveur](screenshots/cluster-serveur.png) **Tableau de bord serveur** : ressources en direct, corrections, terminal |
| ![Diagnostic](screenshots/diagnostics.png) **Assistant de configuration** : ports 80/443, certificats et moteur de proxy | ![Définitions](screenshots/definitions.png) **Définitions** : 19 sources mises à jour automatiquement toutes les heures |

**Entièrement personnalisable : plusieurs thèmes, mode clair ou sombre, votre propre couleur d'accent** (Réglages → Apparence). L'apparence par défaut est *Aurora* en mode clair avec un accent bleu :

![Choix du thème](screenshots/themes.png)

| Aurora (sombre) | Nordic | Exécutif |
|---|---|---|
| ![Aurora](screenshots/theme-aurora.png) | ![Nordic](screenshots/theme-nordic.png) | ![Exécutif](screenshots/theme-executive.png) |

| Obsidian | Ember |
|---|---|
| ![Obsidian](screenshots/theme-obsidian.png) | ![Ember](screenshots/theme-ember.png) |

> Captures réalisées avec des données de démonstration.

## Architecture

```mermaid
flowchart LR
    V[Visiteurs] -->|HTTPS 80 / 443| DP["<b>toutwaf-dp</b><br/>reverse proxy + moteur WAF"]
    DP -->|requêtes saines| APP[(Vos sites et API)]
    DP <-->|politique, événements| CP["<b>toutwaf-cp</b><br/>console + API + stockage"]
    ADM[Administrateur] -->|"https://IP:9443/chemin-secret/"| CP
```

| Composant | Rôle |
|---|---|
| **`toutwaf-dp`** (data plane) | Reçoit le trafic, inspecte chaque requête et chaque réponse, applique la politique. Il **continue de protéger même si la console est arrêtée** (dernière politique en cache). |
| **`toutwaf-cp`** (control plane) | Console web, API REST, politiques versionnées, comptes et droits, événements, sauvegardes, certificats. |
| **`toutwafctl`** | Ligne de commande : sites, politiques, bannissements, sauvegardes, diagnostic. |

Un serveur suffit pour tout installer ; vous pouvez aussi placer plusieurs `toutwaf-dp` derrière un répartiteur, tous pilotés par un seul `toutwaf-cp`.

## Installation

### Prérequis

| | Linux | Windows |
|---|---|---|
| Système | x86_64 ou **ARM 64 bits (aarch64, Raspberry Pi 3/4/5 et Zero 2 W avec un OS 64 bits)**, avec systemd. **Validé** (x86_64) : AlmaLinux 10, Rocky Linux 9, Debian 12.. Le build arm64 n'est [pas encore testé sur du vrai matériel](#limites-connues) ; l'ARM 32 bits (armv7) n'est pas pris en charge | Windows 10/11 ou Windows Server, x64 ou **ARM64 (Windows sur ARM, jamais exécuté : build compilé en croisé et seulement vérifié par son en-tête PE)** (installeur [pas encore validé sur un vrai Windows](#limites-connues)) |
| Ressources | 1 Go de RAM, 2 Go de disque | idem |
| Droits | `root` (sudo) | PowerShell **administrateur** |
| Réseau | ports **80** et **443** libres (sites protégés), port **9443** (console) ; ouverts pour vous dans firewalld ou ufw, voir plus bas | idem (règles du Pare-feu Windows Defender créées par l'installeur) |
| Emplacement | un dossier unique, `/var/toutwaf` (`bin`, `conf`, `data`, `logs`), modifiable avec `--home DIR` | `%ProgramFiles%\ToutWAF`, données dans `%ProgramData%\ToutWAF` |

### Linux

```sh
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash
```

Un **menu interactif** s'affiche (installer, mettre à jour, désinstaller, état, afficher les liens), avec la description de chaque option. L'installeur télécharge les binaires, **vérifie leur empreinte SHA-256**, crée un utilisateur système dédié, installe les services `systemd` durcis, ouvre les ports du pare-feu (voir plus bas), puis affiche à la fin le **récapitulatif** (voir [Premier démarrage](#premier-démarrage)).

Installation sans interaction :

```sh
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --install --yes --public-host waf.exemple.com --console-from 203.0.113.0/24
```

Options principales : `--component dp|cp|all`, `--channel stable|dev`, `--version X.Y.Z`, `--public-host`, `--home DIR`, `--no-firewall`, `--console-from CIDR`, `--lang fr`, `--tarball FICHIER` (hors ligne), `--dry-run`. Toutes les options : `install.sh --help`.

**Où vont les fichiers.** Une nouvelle installation Linux utilise un seul dossier, `/var/toutwaf`, avec `bin/`, `conf/`, `data/` et `logs/` dessous (`--home DIR` ou `TOUTWAF_HOME` pour en choisir un autre) ; les outils en ligne de commande (`toutwafctl`, `toutwaf-cp`, `toutwaf-dp`) sont liés dans `/usr/local/bin`. Une installation faite avant cette disposition garde ses chemins (`/etc/toutwaf`, `/var/lib/toutwaf`, `/var/log/toutwaf`, binaires dans `/usr/local/bin`) et n'est **jamais déplacée**.

**Pare-feu.** Quand firewalld ou ufw est actif, l'installeur ouvre par défaut ce dont les composants installés ont besoin : 80 et 443 pour un data plane, le port de la console (9443) pour un control plane. `--console-from CIDR` n'autorise que cette adresse ou ce réseau à joindre la console (`0.0.0.0/0` est refusé), et `--no-firewall` laisse le pare-feu tranquille. Le port 9444 des agents n'est **jamais** ouvert au public : autorisez-le seulement depuis vos propres serveurs. Sur les hôtes qui n'utilisent que nftables ou iptables, l'installeur ne modifie rien et affiche les commandes exactes. Ensuite, **Réglages → Pare-feu** dans la console montre les ports et peut ouvrir ceux qui manquent.

Pour raccorder un **serveur supplémentaire** (data plane seul) à une console existante :

```sh
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --install --component dp --cp-url https://console.exemple.com:9444 --enroll-token JETON --yes
```

### Windows

Dans PowerShell, **en administrateur** :

```powershell
irm https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.ps1 | iex
```

Avec options :

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.ps1))) -Install -PublicHost waf.exemple.com
```

### Mettre à jour, vérifier, désinstaller

```sh
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --update      # met à jour (sauvegarde avant, retour arrière automatique si échec)
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --status      # état de santé
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --links       # réaffiche les liens d'accès
curl -fsSL https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/install.sh | sudo bash -s -- --uninstall   # désinstalle (ajoutez --purge pour tout effacer)
```

## Premier démarrage

À la fin de l'installation, l'installeur affiche un encadré avec tout ce qu'il faut :

1. **Le lien sécurisé de la console**, sous la forme `https://<IP>:9443/<chemin-secret>/`, donné pour **chaque adresse locale et pour l'adresse publique**. Le chemin secret est aléatoire : toute autre adresse du port 9443 renvoie une page 404 neutre.
2. **L'identifiant et le mot de passe** de l'administrateur, générés et **affichés une seule fois**.
3. **Un lien d'installation à usage unique** qui ouvre un assistant pour choisir votre propre lien secret, votre identifiant et votre mot de passe.
4. **Les ports** ouverts par l'installeur, et les commandes exactes pour ceux que vous devez ouvrir vous-même (nftables, iptables, `--no-firewall`). N'oubliez pas le groupe de sécurité de votre hébergeur.

Le même récapitulatif est enregistré dans `/var/toutwaf/conf/INSTALL-SUMMARY.txt` (lisible par `root` uniquement). Le lien secret, l'identifiant et le mot de passe se **changent ensuite dans Réglages → Accès** et **Mon compte**.

| Port | Usage | À ouvrir ? |
|---|---|---|
| 80 et 443 / TCP | Trafic des sites protégés (`toutwaf-dp`) | Oui |
| 9443 / TCP | Console d'administration (`toutwaf-cp`) | Ouvert par l'installeur ; idéalement limité à votre réseau d'administration (`--console-from`) |
| 9444 / TCP | Raccordement de serveurs `toutwaf-dp` distants et d'agents d'hôte | Jamais ouvert au public par l'installeur : autorisez-le seulement depuis vos propres serveurs |

**Protéger votre premier site, en 5 minutes :**

1. Ouvrez la console et suivez l'assistant (ou passez-le et ajoutez un site plus tard depuis **Sites**) : saisissez le **domaine** et l'adresse de votre **serveur d'origine** ; l'aide à côté de ce champ donne des exemples.
2. ToutWAF détecte votre technologie (couches, confiance, indices), propose un modèle de politique adapté, et offre un **certificat gratuit** (Let's Encrypt).
3. Le site démarre en **mode détection** : rien n'est bloqué, tout est observé.
4. Faites pointer votre DNS vers ToutWAF, laissez tourner quelques jours, consultez le **rapport** (ce qui aurait été bloqué, les faux positifs probables, les exceptions proposées).
5. Passez en **mode blocage** en un clic, avec retour arrière en un clic.

Commandes utiles : `toutwafctl doctor` (diagnostic), `toutwaf-cp admin reset-password --user admin` (mot de passe oublié), `toutwaf-cp setup-link --regenerate` (nouveau lien d'installation).

## Canaux : stable et bêta

| Canal | Branche | Pour qui | Installation par défaut |
|---|---|---|---|
| **stable** | [`main`](https://github.com/qu3ntin01/toutwaf/tree/main) | production | `…/main/install.sh` |
| **bêta (dev)** | [`dev`](https://github.com/qu3ntin01/toutwaf/tree/dev) | tests, nouveautés | `…/dev/install.sh` |

L'installeur retient le canal choisi (`<home>/conf/installer.conf`) ; `--channel stable|dev` permet d'en changer. Le canal peut aussi se choisir sur la page **Mises à jour** de la console.

### Mettre à jour depuis la console

La page **Mises à jour** (menu Administration) affiche la version installée, la dernière version du canal choisi et ses notes de version. Le control plane interroge le canal toutes les 5 minutes environ et la console annonce aussitôt une nouvelle version. **Mettre à jour maintenant** télécharge la version, vérifie son empreinte, l'installe et redémarre les services **de ce serveur**, avec une progression en direct ; si la nouvelle version ne démarre pas, la précédente est restaurée automatiquement. Rien n'est proposé quand le canal est plus ancien que la version installée (pas de rétrogradation silencieuse). Les autres serveurs data plane se mettent à jour par les campagnes progressives de la console ou en relançant l'installeur dessus.

## Édition gratuite

Sans licence ni inscription, ToutWAF fonctionne en **édition gratuite (Free)**, gratuite, y compris à titre professionnel : **jusqu'à 3 sites protégés, 1 nœud, 2 utilisateurs, 1 organisation et 5 millions de requêtes autorisées par mois** (les attaques bloquées ne sont pas comptées). Une inscription gratuite, **facultative** (adresse e-mail confirmée, Administration > Licence), fait passer l'installation en **Free+** : **5 sites et 8 millions de requêtes autorisées par mois** (mêmes autres limites ; les quotas ne s'additionnent pas). Les plafonds s'appliquent à l'ensemble de l'installation, pas à chaque serveur. Le volume mensuel est annoncé, jamais appliqué par une coupure : avertissement à 80 % puis à 100 %, puis, si le dépassement dure, demande de passage à une offre payante avec une période de grâce annoncée (30 jours par défaut). Le trafic, la protection et la console ne sont jamais interrompus ; seule la création d'un nouveau site au-delà du plafond est refusée, avec la limite et le nombre utilisé. La protection WAF, l'authentification à deux facteurs et les mises à jour de sécurité sont dans toutes les offres.

Plus de sites ou de nœuds (Pro : 15 sites et 2 nœuds ; Agency : 50 sites et 5 nœuds ; Enterprise : plafonds selon devis) et les fonctions avancées sont sous licence : équilibrage de charge avancé, plusieurs organisations (locataires, MSSP), connexion d'entreprise (OIDC, SAML, SCIM), intégrations SIEM / SOAR / tickets / renseignement sur les menaces et sauvegardes hors site. Elles restent visibles dans la console, verrouillées, avec un lien vers les offres ; elles ne sont jamais cachées. À l'expiration d'une licence payante : 7 jours de grâce (tout fonctionne, avec des avertissements avant et après l'échéance), puis retour aux droits de l'édition gratuite, sans aucune coupure : vos sites restent protégés, la dernière politique sûre et la protection de base sont conservées, le WAF n'est jamais désactivé et le trafic n'est jamais coupé ; seules les nouvelles configurations et les fonctions avancées sont limitées, et les sites au-delà du quota gratuit sont figés ; le renouvellement rétablit tout immédiatement. Free et Free + ne sont pas concernées. Tout le reste décrit ici est le même produit ; pour des limites plus élevées ou les fonctions avancées, contactez votre fournisseur ToutWAF.

## Limites connues

Soyons transparents sur ce qui n'est pas (encore) couvert :

- **Plateformes** : installation validée de bout en bout sur AlmaLinux 10, Rocky Linux 9 et Debian 12 avec les binaires de cette version ; AlmaLinux 9 et Ubuntu 24.04 ont passé les essais précédents sur une version antérieure. Les autres distributions ne sont pas testées. **Windows** : l'agent d'hôte (cluster) est testé sur un vrai Windows Server 2025 (audit, mesures, scan Microsoft Defender, terminal) ; le script d'installation Windows lui-même n'est pas encore validé de bout en bout sur un vrai poste. **ARM64 (Raspberry Pi, Graviton, Ampere)** : la release contient un paquet linux-arm64, compilé en croisé et vérifié uniquement sous émulation (QEMU) : démarrage, sondes de santé, requête proxifiée, injection SQL bloquée. Il n'a **pas été testé sur du vrai matériel ARM** et aucun chiffre de performance n'est donné. Un Raspberry Pi demande un OS **64 bits** (Raspberry Pi OS 64 bits, Ubuntu ou Debian arm64) ; l'ARM 32 bits (armv7, Raspberry Pi OS 32 bits) n'est pas pris en charge et l'installeur s'arrête avec un message. **Windows sur ARM64** : la release contient un paquet windows-arm64 (compilé en croisé ; seul le type de machine PE 0xAA64 a été vérifié), il n'a jamais été exécuté sous Windows sur ARM.
- **Mises à jour depuis la console** : elles s'installent sur le serveur qui héberge la console, sous Linux avec systemd uniquement (ailleurs, par exemple sous Windows, la page affiche la commande à lancer) ; les autres nœuds suivent par les campagnes de mise à jour ou l'installeur. **Automatisation du pare-feu** : firewalld et ufw (et les règles du Pare-feu Windows Defender créées par l'installeur) ; avec nftables ou iptables, vous obtenez les commandes à lancer.
- **Désactivé par défaut** : HTTP/3 (QUIC, UDP ; `--http3` à l'installation ou `listen.h3`, avec le port UDP ouvert dans le pare-feu).
- **Pas encore disponible** : inspection du contenu des messages gRPC.
- **Peu éprouvé** : SSO SAML (OIDC testé), téléchargement automatique toutes les heures des versions d'OWASP CRS depuis GitHub sur plusieurs jours (le jeu CRS 4.31 complet est, lui, testé dans notre banc), certificats DNS-01 chez Cloudflare/OVH/Route 53, intégrations tierces (SIEM, tickets).
- **Détection** : mesurée avec un outil indépendant (GoTestWAF : 673/673 attaques bloquées, 0/141 faux positifs) et sur un jeu de charges publiques jamais vu pendant le développement (89,9 % en brut ; 99,95 % une fois écartés les fragments de bruit qui ne sont pas des attaques, liste communiquée à nos relecteurs). Aucun WAF n'attrape tout : prévoyez d'ajuster des exceptions pour vos applications. Compromis connus : opérateurs de type MongoDB (`$ne`, `$where`) dans les champs JSON/formulaire et deux `../` ou plus dans une valeur sont bloqués.
- **Performances** : mesurées sur une machine de test partagée (quelques milliers de requêtes par seconde par instance). Pour votre charge, mesurez sur votre matériel avant la mise en production.
- Les traductions de la console et des messages d'erreur ont été rédigées avec l'aide d'outils automatiques et n'ont pas encore été relues par des locuteurs natifs.
- **Peu éprouvé sur du vrai matériel** : interfaces réseau (VLAN, agrégat, IPv6), résilience (essais sur plusieurs nœuds simulés, aucune vraie attaque, aucun vrai compte Cloudflare), TLS entre nœuds du débordement, restauration sur un vrai serveur neuf. Détails dans la documentation.
- Aucune certification (ANSSI, PCI DSS, ISO 27001) n'est revendiquée.

Cibles non compilées pour cette version :
- `linux-arm64` : disabled in settings
- `freebsd-arm64` : disabled in settings

## Versions et téléchargements

**Version 0.8.0**

| Fichier | Système | Architecture | Taille | SHA-256 |
|---|---|---|---:|---|
| `toutwaf-linux-amd64.tar.gz` | linux | amd64 | 83.2 MiB | `202c627082db1a1d27f3d957f3c8d7de5b0c321e61b27c6d8c40877afbd20672` |
| `toutwaf-freebsd-amd64.tar.gz` | freebsd | amd64 | 83.0 MiB | `4cf793068c0e02cde6727af0ca530004082e70b5e5d83fdbb8bd8e1a67c211fc` |
| `toutwaf-windows-amd64.zip` | windows | amd64 | 86.6 MiB | `177e95efdb0cc448993792c7d6b8c149c297f981d01ed7b861a704d192d79d16` |
| `toutwaf-windows-arm64.zip` | windows | arm64 | 83.1 MiB | `ae6dff709fd2e926b038c3bd47817890a2b331d3c712e2bd8fd4ad3f7e980bc3` |
| `toutwaf-extras.tar.gz` | any | any | 22.7 MiB | `c941fdec22b11302047302e9dab78190fb9cfd3345c272bb482ed85dcf76a8c9` |

Les fichiers `toutwaf-extras*.tar.gz` (système et architecture `any`) sont les extras de la version : l'agent hôte pour Windows, qu'une console remet aux autres machines. L'installateur les télécharge, les vérifie (SHA-256 et signature) et les installe avec l'archive de la plateforme ; une installation sans eux fonctionne et ne propose pas Windows.


| Version | Date | Statut | Dossier |
|---|---|---|---|
| `0.8.0` | 2026-12-13T02:36:55Z | **actuelle** | `releases/0.8.0/` |
| `0.7.15` | 2026-12-10T18:21:24Z | disponible | `releases/0.7.15/` |
| `0.7.14` | 2026-12-10T05:07:12Z | disponible | `releases/0.7.14/` |
| `0.7.13` | 2026-12-09T18:43:59Z | disponible | `releases/0.7.13/` |
| `0.7.12` | 2026-12-09T13:48:20Z | disponible | `releases/0.7.12/` |
| `0.7.11` | 2026-12-09T05:53:44Z | disponible | `releases/0.7.11/` |
| `0.7.10` | 2026-12-08T03:32:23Z | disponible | `releases/0.7.10/` |
| `0.7.9` | 2026-12-07T11:28:56Z | disponible | `releases/0.7.9/` |
| `0.7.8` | 2026-12-06T22:04:19Z | disponible | `releases/0.7.8/` |
| `0.7.7` | 2026-12-06T08:29:06Z | disponible | `releases/0.7.7/` |
| `0.7.6` | 2026-11-28T20:21:14Z | disponible | `releases/0.7.6/` |
| `0.7.5` | 2026-11-28T06:27:42Z | disponible | `releases/0.7.5/` |
| `0.7.4` | 2026-11-23T18:38:52Z | disponible | `releases/0.7.4/` |
| `0.7.3` | 2026-11-23T07:06:58Z | disponible | `releases/0.7.3/` |
| `0.7.2` | 2026-11-22T04:36:24Z | disponible | `releases/0.7.2/` |
| `0.7.0` | 2026-11-21T04:16:01Z | disponible | `releases/0.7.0/` |
| `0.6.3` | 2026-11-20T10:09:17Z | disponible | `releases/0.6.3/` |
| `0.6.2` | 2026-11-20T05:47:42Z | disponible | `releases/0.6.2/` |
| `0.6.1` | 2026-11-19T17:17:35Z | disponible | `releases/0.6.1/` |
| `0.6.0` | 2026-11-16T17:24:34Z | disponible | `releases/0.6.0/` |
| `0.5.9` | 2026-11-16T12:06:04Z | disponible | `releases/0.5.9/` |
| `0.5.8` | 2026-11-16T00:24:15Z | disponible | `releases/0.5.8/` |
| `0.5.7` | 2026-11-15T20:47:03Z | disponible | `releases/0.5.7/` |
| `0.5.6` | 2026-11-14T02:52:30Z | disponible | `releases/0.5.6/` |
| `0.5.5` | 2026-11-11T16:11:16Z | disponible | `releases/0.5.5/` |
| `0.5.4` | 2026-11-10T13:16:18Z | disponible | `releases/0.5.4/` |
| `0.5.3` | 2026-11-09T22:35:43Z | disponible | `releases/0.5.3/` |
| `0.5.2` | 2026-11-08T14:22:15Z | disponible | `releases/0.5.2/` |
| `0.5.1` | 2026-11-08T05:55:10Z | disponible | `releases/0.5.1/` |
| `0.5.0` | 2026-11-07T23:29:58Z | disponible | `releases/0.5.0/` |
| `0.4.4` | 2026-11-07T02:11:39Z | disponible | `releases/0.4.4/` |
| `0.4.3` | 2026-11-03T10:16:08Z | disponible | `releases/0.4.3/` |
| `0.3.1` | 2026-10-18T07:59:16Z | disponible | `releases/0.3.1/` |
| `0.2.0-dev.7` | 2026-10-05T14:28:05Z | disponible | `releases/0.2.0-dev.7/` |
| `0.2.0-dev.6` | 2026-10-04T18:03:29Z | disponible | `releases/0.2.0-dev.6/` |
| `0.2.0-dev.5` | 2026-10-03T17:20:42Z | disponible | `releases/0.2.0-dev.5/` |
| `0.2.0-dev.4` | 2026-10-03T13:59:43Z | disponible | `releases/0.2.0-dev.4/` |
| `0.2.0-dev.1` | 2026-10-02T14:59:13Z | disponible | `releases/0.2.0-dev.1/` |

Les notes de chaque version sont dans [CHANGELOG.md](CHANGELOG.md).

### Vérifier un téléchargement

Chaque dossier de version contient un fichier `SHA256SUMS` ; `channel.json` répète les empreintes de la version courante. L'installeur les vérifie automatiquement. Pour vérifier à la main :

```sh
cd releases/0.8.0 && sha256sum -c SHA256SUMS --ignore-missing
```

### Vérifier une version

À partir de la version 0.2.0-dev.7, chaque dossier de version contient aussi `SHA256SUMS.sig` : le base64 de la signature Ed25519 brute (64 octets) du fichier `SHA256SUMS` exact. Les installeurs la vérifient par défaut avec une clé publique intégrée au script d'installation (identifiant `c60cbb7d62ea7c7e`) et refusent une version dont la signature est invalide, ou absente pour 0.2.0-dev.7 et suivantes ; les versions antérieures à 0.2.0-dev.7 ont été publiées sans signature (empreintes seulement). La clé publique répétée dans `channel.json` est informative et ne sert jamais à faire confiance à une version : prenez la clé dans le script d'installation ou auprès de votre éditeur. Clé publique (brute, base64) : `Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=`. Pour vérifier à la main (OpenSSL 3 ou plus) :

```sh
V=0.8.0; R=https://raw.githubusercontent.com/qu3ntin01/toutwaf/main/releases/$V
curl -fsSLO "$R/SHA256SUMS" -O "$R/SHA256SUMS.sig"
{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; echo 'Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=' | base64 -d; } | openssl pkey -pubin -inform DER -out release.pem
base64 -d SHA256SUMS.sig > sig.bin
openssl pkeyutl -verify -pubin -inkey release.pem -rawin -in SHA256SUMS -sigfile sig.bin   # « Signature Verified Successfully »
sha256sum -c SHA256SUMS --ignore-missing
```

Une version signée avec une autre clé, ou modifiée après la signature, échoue avec « Signature Verification Failure ». Pour faire confiance à une autre clé (miroir privé), définissez `TOUTWAF_RELEASE_PUBKEY` ou créez `<home>/conf/release.pub` avant l'installation.

<!-- installer-fingerprints -->
**Empreintes SHA-256 des installateurs de la version 0.8.0** : à comparer avec celles du script que vous avez téléchargé (elles sont aussi dans le `SHA256SUMS` signé). La commande en une ligne (`curl | bash`) est un acte de confiance dans HTTPS et dans le compte qui publie ce dépôt ; la parade est de télécharger, comparer, vérifier, puis lancer :

| Fichier | SHA-256 |
|---|---|
| install.sh | `52ba229085b1c30735999a6ec8b62430ea34d3f0cfe20e087ddad5495f58bcc7` |
| install.ps1 | `6e17ad0064184b82fc2224c0b857672e30aa6ae4cf5b1e704ff546d749d2214f` |
| install-freebsd.sh | `41d12a3047f720a73f914dab43119b0725766b2be92da98fd1aa3a783962195e` |

```sh
curl -fsSLO https://repo.qu3ntin.com/toutwaf/toutwaf/-/raw/main/install.sh
sha256sum install.sh        # à comparer avec la table ci-dessus (et avec le site)
bash install.sh --verify-self   # vérifie le fichier contre le SHA256SUMS signé
sudo bash install.sh
```

Sous Windows : `-VerifySelf` (`install.ps1 -VerifySelf`).
<!-- /installer-fingerprints -->

## Licence et support

ToutWAF est un logiciel propriétaire : voir [LICENSE](LICENSE). Pour le support, la licence commerciale ou un signalement de sécurité, contactez votre fournisseur ToutWAF.
