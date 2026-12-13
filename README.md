# ToutWAF : modules d'intégration / integration modules

> **Les versions 0.1.0 ont été retirées (défauts de sécurité corrigés en 0.1.1) : mettez à jour. / The 0.1.0 versions have been withdrawn (security defects fixed in 0.1.1): update.**

*Français d'abord, English below.*

## Français

> **Mise à jour de sécurité : les versions 0.1.0 ont été retirées (défauts de sécurité corrigés en 0.1.1) : mettez à jour.**
> Une revue de sécurité indépendante a trouvé de vrais défauts dans les modules 0.1.0 ; les archives 0.1.0 concernées ne sont plus dans `dist/` (elles ne subsistent que dans l'historique git) et chaque module corrigé est publié en 0.1.1. Corrigé, entre autres :
> - contournement des chemins exclus (`exclude_paths`) dans les modules de CMS et de forum ;
> - liste « ne jamais bannir » (`never_ban`) qui se recoupait mal avec les adresses de confiance et les adresses propres de la machine ;
> - jeton d'API envoyé vers une nouvelle adresse après un changement d'URL de configuration (le jeton est désormais effacé ou refusé) ;
> - synchronisation des panels et des plateformes PaaS pouvant supprimer en masse des sites ToutWAF à partir d'un inventaire vide ou partiel (désormais refusé sauf `--force-delete`) ;
> - installeurs qui acceptaient un fichier de configuration (contenant le jeton) appartenant à un autre utilisateur ou lisible par tous, dont le bloc inséré ne s'exécutait jamais, ou qui écrasaient un lien symbolique de l'administrateur ;
> - jetons ToutWAF complets recopiés dans quelques fichiers de preuve (masqués).
> Si vous avez installé une version 0.1.0, remplacez-la par la 0.1.1 ci-dessous. Les modules sans changement restent en 0.1.0 (ils n'étaient pas concernés).

Cette branche `modules` du dépôt public publie les **modules d'intégration** de ToutWAF (plugins, SDK, panels d'hébergement, distributions pare-feu, modules d'infrastructure) en version 0.1.0 ou 0.1.1 (voir l'avis de sécurité ci-dessous), avec leurs sommes de contrôle signées. Elle ne contient pas le produit : pour ToutWAF lui-même, voir la branche `main`. Les pages de présentation et les tutoriels sont sur le site, section Modules (menu Store).

Tous les modules demandent ToutWAF 0.8.0 ou plus récent et sont sous licence MIT (voir `LICENSE`, licence provisoire : le choix définitif appartient au propriétaire du projet).

### Modules

#### Testés (16)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| Drupal | 0.1.1 | testé | [`toutwaf-drupal-0.1.1.zip`](dist/toutwaf-drupal-0.1.1.zip) | `176fb81c4e886b81…` |
| fail2ban | 0.1.1 | testé | [`toutwaf-fail2ban-0.1.1.tar.gz`](dist/toutwaf-fail2ban-0.1.1.tar.gz) | `86df2846fc9fa8b4…` |
| Intégration Home Assistant | 0.1.0 | testé | [`toutwaf-homeassistant-0.1.0.zip`](dist/toutwaf-homeassistant-0.1.0.zip) | `ef050ec91db262e4…` |
| Joomla | 0.1.1 | testé | [`toutwaf-joomla-0.1.1.zip`](dist/toutwaf-joomla-0.1.1.zip) | `fff08d70c1ac3a8a…` |
| MediaWiki | 0.1.1 | testé | [`toutwaf-mediawiki-0.1.1.zip`](dist/toutwaf-mediawiki-0.1.1.zip) | `5b5c5434069f0093…` |
| Nextcloud | 0.1.1 | testé | [`toutwaf-nextcloud-0.1.1.zip`](dist/toutwaf-nextcloud-0.1.1.zip) | `8101dc0bf4107d34…` |
| nginx / OpenResty | 0.1.0 | testé | [`toutwaf-nginx-0.1.0.tar.gz`](dist/toutwaf-nginx-0.1.0.tar.gz) | `60f16ab8bcdeddc5…` |
| Panels web : moteur commun | 0.1.1 | testé | [`toutwaf-panel-core-0.1.1.tar.gz`](dist/toutwaf-panel-core-0.1.1.tar.gz) | `87902cdd2b8fa760…` |
| phpBB | 0.1.1 | testé | [`toutwaf-phpbb-0.1.1.zip`](dist/toutwaf-phpbb-0.1.1.zip) | `8fc2b27d6e214438…` |
| PrestaShop | 0.1.1 | testé | [`toutwaf-prestashop-0.1.1.zip`](dist/toutwaf-prestashop-0.1.1.zip) | `1ad30e9d95094e0a…` |
| SDK JavaScript / TypeScript (@toutwaf/client) | 0.1.0 | testé | [`toutwaf-sdk-js-0.1.0.tar.gz`](dist/toutwaf-sdk-js-0.1.0.tar.gz) | `dc4f2652b723aad3…` |
| SDK PHP | 0.1.1 | testé | [`toutwaf-php-sdk-0.1.1.zip`](dist/toutwaf-php-sdk-0.1.1.zip) | `518f0a6d770e0bb5…` |
| SDK Python et commande toutwaf | 0.1.0 | testé | [`toutwaf-sdk-python-0.1.0.tar.gz`](dist/toutwaf-sdk-python-0.1.0.tar.gz) | `d1d738aaa9bbe3c5…` |
| Terraform (module avec le fournisseur restapi) | 0.1.0 | testé | [`toutwaf-terraform-0.1.0.tar.gz`](dist/toutwaf-terraform-0.1.0.tar.gz) | `cab8ffefcf1af1b9…` |
| Traefik / Caddy / HAProxy / Envoy | 0.1.0 | testé | [`toutwaf-proxies-0.1.0.tar.gz`](dist/toutwaf-proxies-0.1.0.tar.gz) | `87ab77ff01e230b5…` |
| WordPress | 0.1.1 | testé | [`toutwaf-wordpress-0.1.1.zip`](dist/toutwaf-wordpress-0.1.1.zip) | `b198290d67ab706a…` |

#### Partiels (19)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| Ajenti | 0.1.1 | partiel | [`toutwaf-ajenti-0.1.1.tar.gz`](dist/toutwaf-ajenti-0.1.1.tar.gz) | `c4cc45179a8f6edf…` |
| Ansible (collection toutwaf.waf) | 0.1.1 | partiel | [`toutwaf-ansible-0.1.1.tar.gz`](dist/toutwaf-ansible-0.1.1.tar.gz) | `5e4ced9fe17046b6…` |
| Cloudron | 0.1.1 | partiel | [`toutwaf-cloudron-0.1.1.tar.gz`](dist/toutwaf-cloudron-0.1.1.tar.gz) | `eb0035d6b8697794…` |
| CyberPanel | 0.1.1 | partiel | [`toutwaf-cyberpanel-0.1.1.tar.gz`](dist/toutwaf-cyberpanel-0.1.1.tar.gz) | `e57bbcedc56af3e9…` |
| Docker / Compose | 0.1.0 | partiel | [`toutwaf-docker-0.1.0.tar.gz`](dist/toutwaf-docker-0.1.0.tar.gz) | `88410dbf880d04d3…` |
| Docker / Traefik / Caddy (étiquettes) | 0.1.1 | partiel | [`toutwaf-docker-labels-0.1.1.tar.gz`](dist/toutwaf-docker-labels-0.1.1.tar.gz) | `63b0992360322b75…` |
| Froxlor | 0.1.1 | partiel | [`toutwaf-froxlor-0.1.1.tar.gz`](dist/toutwaf-froxlor-0.1.1.tar.gz) | `49463c4120886212…` |
| Helm (Ingress nginx / Traefik) | 0.1.0 | partiel | [`toutwaf-helm-0.1.0.tar.gz`](dist/toutwaf-helm-0.1.0.tar.gz) | `2e3a3328e9e438bc…` |
| HestiaCP | 0.1.1 | partiel | [`toutwaf-hestiacp-0.1.1.tar.gz`](dist/toutwaf-hestiacp-0.1.1.tar.gz) | `cdb2d0612f9232ea…` |
| Intégration continue (GitHub Action et GitLab CI) | 0.1.0 | partiel | [`toutwaf-ci-0.1.0.tar.gz`](dist/toutwaf-ci-0.1.0.tar.gz) | `dfc92f423ceeac1f…` |
| ISPConfig 3 | 0.1.1 | partiel | [`toutwaf-ispconfig-0.1.1.tar.gz`](dist/toutwaf-ispconfig-0.1.1.tar.gz) | `5615aa35f834de85…` |
| Nœud communautaire n8n | 0.1.0 | partiel | [`toutwaf-n8n-node-0.1.0.tar.gz`](dist/toutwaf-n8n-node-0.1.0.tar.gz) | `9e232d7a48a15db3…` |
| Origine : IP réelle et verrouillage | 0.1.1 | partiel | [`toutwaf-origine-0.1.1.tar.gz`](dist/toutwaf-origine-0.1.1.tar.gz) | `87fd96980ce4780d…` |
| PaaS auto-hébergés : socle commun | 0.1.1 | partiel | [`toutwaf-paas-core-0.1.1.tar.gz`](dist/toutwaf-paas-core-0.1.1.tar.gz) | `79441d4cc5e24914…` |
| Portainer | 0.1.1 | partiel | [`toutwaf-portainer-0.1.1.tar.gz`](dist/toutwaf-portainer-0.1.1.tar.gz) | `441c75f84efdf6a9…` |
| Prometheus et Grafana | 0.1.0 | partiel | [`toutwaf-prometheus-grafana-0.1.0.zip`](dist/toutwaf-prometheus-grafana-0.1.0.zip) | `89e61d944c192579…` |
| VestaCP | 0.1.1 | partiel | [`toutwaf-vestacp-0.1.1.tar.gz`](dist/toutwaf-vestacp-0.1.1.tar.gz) | `3eab04efc422724c…` |
| Virtualmin / Webmin | 0.1.1 | partiel | [`toutwaf-virtualmin-0.1.1.tar.gz`](dist/toutwaf-virtualmin-0.1.1.tar.gz) | `0d65fb53f9d404d0…` |
| WHMCS (simulé) | 0.1.1 | partiel | [`toutwaf-whmcs-0.1.1.zip`](dist/toutwaf-whmcs-0.1.1.zip) | `63ce2d1f05804c8f…` |

#### Expérimentaux (17)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| aaPanel (BT) | 0.1.1 | expérimental | [`toutwaf-aapanel-0.1.1.tar.gz`](dist/toutwaf-aapanel-0.1.1.tar.gz) | `a1f6198ecb7565e0…` |
| CapRover | 0.1.1 | expérimental | [`toutwaf-caprover-0.1.1.tar.gz`](dist/toutwaf-caprover-0.1.1.tar.gz) | `4cee08e6e0e8000a…` |
| CentOS Web Panel (CWP) | 0.1.1 | expérimental | [`toutwaf-centos-web-panel-0.1.1.tar.gz`](dist/toutwaf-centos-web-panel-0.1.1.tar.gz) | `8afb2c2d015c7838…` |
| CloudPanel | 0.1.1 | expérimental | [`toutwaf-cloudpanel-0.1.1.tar.gz`](dist/toutwaf-cloudpanel-0.1.1.tar.gz) | `a1bb24d962270123…` |
| Coolify | 0.1.1 | expérimental | [`toutwaf-coolify-0.1.1.tar.gz`](dist/toutwaf-coolify-0.1.1.tar.gz) | `4d788bae258a460b…` |
| cPanel & WHM | 0.1.1 | expérimental | [`toutwaf-cpanel-0.1.1.tar.gz`](dist/toutwaf-cpanel-0.1.1.tar.gz) | `0433e0ac6bcbb00a…` |
| DirectAdmin | 0.1.1 | expérimental | [`toutwaf-directadmin-0.1.1.tar.gz`](dist/toutwaf-directadmin-0.1.1.tar.gz) | `7a498383eefc2ac3…` |
| Dokploy | 0.1.1 | expérimental | [`toutwaf-dokploy-0.1.1.tar.gz`](dist/toutwaf-dokploy-0.1.1.tar.gz) | `ac04ef866a45f485…` |
| Easypanel | 0.1.1 | expérimental | [`toutwaf-easypanel-0.1.1.tar.gz`](dist/toutwaf-easypanel-0.1.1.tar.gz) | `1edcd70de29bf7f4…` |
| FASTPANEL | 0.1.1 | expérimental | [`toutwaf-fastpanel-0.1.1.tar.gz`](dist/toutwaf-fastpanel-0.1.1.tar.gz) | `6637dd2259400420…` |
| InterWorx | 0.1.1 | expérimental | [`toutwaf-interworx-0.1.1.tar.gz`](dist/toutwaf-interworx-0.1.1.tar.gz) | `4dbaf9d98d0e148e…` |
| OPNsense (plugin os-toutwaf) | 0.1.1 | expérimental | [`toutwaf-opnsense-0.1.1.tar.gz`](dist/toutwaf-opnsense-0.1.1.tar.gz) | `79a35adf11e61e43…` |
| pfSense (paquet pfSense-pkg-toutwaf) | 0.1.1 | expérimental | [`toutwaf-pfsense-0.1.1.tar.gz`](dist/toutwaf-pfsense-0.1.1.tar.gz) | `d5b897a38ed8e9d3…` |
| Plesk | 0.1.1 | expérimental | [`toutwaf-plesk-0.1.1.tar.gz`](dist/toutwaf-plesk-0.1.1.tar.gz) | `4a24809889efff25…` |
| SIEM (Elastic / OpenSearch, Graylog, Wazuh) | 0.1.0 | expérimental | [`toutwaf-siem-0.1.0.tar.gz`](dist/toutwaf-siem-0.1.0.tar.gz) | `808c31a73c557ae9…` |
| Webuzo | 0.1.1 | expérimental | [`toutwaf-webuzo-0.1.1.tar.gz`](dist/toutwaf-webuzo-0.1.1.tar.gz) | `252c554b0e0a11ff…` |
| Zabbix | 0.1.0 | expérimental | [`toutwaf-zabbix-0.1.0.tar.gz`](dist/toutwaf-zabbix-0.1.0.tar.gz) | `510b3328d1882d4b…` |

Les empreintes complètes sont dans `dist/SHA256SUMS` et `MODULES.json` (id, version, badge, fichier, sha256, taille).

### Ce que signifient les badges

- **testé** : essayé de bout en bout contre le logiciel réel visé (version indiquée dans le module) et contre ToutWAF 0.8.0 ou une simulation fidèle de son API.
- **partiel** : une partie seulement a pu être essayée pour de vrai ; le reste est vérifié par des tests statiques ou contre une simulation.
- **expérimental** : écrit d'après la documentation du logiciel visé, non essayé contre ce logiciel ; à tester chez vous avant toute production.

Chaque module contient un fichier `module.json` qui liste précisément ce qui a été testé (`tested_with`) et ce qui ne l'a pas été (`not_tested`).

### Vérifier un téléchargement

`dist/SHA256SUMS` liste les 52 archives ; `dist/SHA256SUMS.sig` est la signature Ed25519 (base64, 64 octets) de ce fichier exact, faite avec la clé de publication de ToutWAF (identifiant `c60cbb7d62ea7c7e`, clé publique brute en base64 : `Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=`). C'est la même clé que celle des versions de ToutWAF ; prenez-la dans le script d'installation ou auprès de votre fournisseur plutôt que dans cette page.

```sh
R=https://raw.githubusercontent.com/qu3ntin01/toutwaf/modules/dist
curl -fsSLO "$R/SHA256SUMS" -O "$R/SHA256SUMS.sig" -O "$R/toutwaf-nginx-0.1.0.tar.gz"
sha256sum --ignore-missing -c SHA256SUMS      # toutwaf-nginx-0.1.0.tar.gz: OK
{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; echo 'Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=' | base64 -d; } | openssl pkey -pubin -inform DER -out release.pem
base64 -d SHA256SUMS.sig > sig.bin
openssl pkeyutl -verify -pubin -inkey release.pem -rawin -in SHA256SUMS -sigfile sig.bin   # "Signature Verified Successfully"
```

### Limites, en toute honnêteté

- Versions 0.1.x : premières publications, des défauts sont probables (la 0.1.1 corrige ceux d'une revue de sécurité, pas forcément les suivants). Les modules « partiel » et « expérimental » ne doivent pas être mis en production sans vos propres essais.
- La signature couvre la liste des empreintes, pas les fichiers `README.md` et `MODULES.json`, qui sont des commodités.
- Les archives sont reproductibles (même contenu, mêmes octets) mais les modules ne sont pas encore publiés dans les registres officiels (WordPress.org, Packagist, npm, PyPI, Terraform Registry, etc.) : on installe depuis ces archives.
- Les intégrations tierces évoluent ; la plateforme et la version essayées sont indiquées dans chaque `module.json`.

## English

> **Security update: the 0.1.0 versions have been withdrawn (security defects fixed in 0.1.1): update.**
> An independent security review found real defects in the 0.1.0 modules; the affected 0.1.0 archives are no longer in `dist/` (they remain in git history only) and each fixed module is published as 0.1.1. Fixed, among others:
> - bypass of excluded paths (`exclude_paths`) in the CMS and forum modules;
> - "never ban" list (`never_ban`) that did not overlap correctly with trusted addresses and the machine's own addresses;
> - API token sent to a new address after the configured URL was changed (the token is now cleared or refused);
> - panel and PaaS synchronisation that could mass-delete ToutWAF sites from an empty or partial inventory (now refused unless `--force-delete`);
> - installers that accepted a configuration file (holding the token) owned by another user or world-readable, that inserted their block where it never ran, or that overwrote an administrator's symbolic link;
> - full ToutWAF tokens copied into a few evidence files (masked).
> If you installed a 0.1.0 version, replace it with the 0.1.1 listed below. Modules that did not change stay at 0.1.0 (they were not concerned).

This `modules` branch of the public repository publishes the ToutWAF **integration modules** (plugins, SDKs, hosting panels, firewall distributions, infrastructure modules) at version 0.1.0 or 0.1.1 (see the security notice below), with signed checksums. It does not hold the product itself: see the `main` branch for ToutWAF. The presentation pages and tutorials are on the website, Modules section (Store menu).

Every module needs ToutWAF 0.8.0 or later and is licensed MIT (see `LICENSE`; provisional: the final choice belongs to the project owner).

### Modules

#### Tested (16)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| Drupal | 0.1.1 | tested | [`toutwaf-drupal-0.1.1.zip`](dist/toutwaf-drupal-0.1.1.zip) | `176fb81c4e886b81…` |
| fail2ban | 0.1.1 | tested | [`toutwaf-fail2ban-0.1.1.tar.gz`](dist/toutwaf-fail2ban-0.1.1.tar.gz) | `86df2846fc9fa8b4…` |
| Home Assistant integration | 0.1.0 | tested | [`toutwaf-homeassistant-0.1.0.zip`](dist/toutwaf-homeassistant-0.1.0.zip) | `ef050ec91db262e4…` |
| JavaScript / TypeScript SDK (@toutwaf/client) | 0.1.0 | tested | [`toutwaf-sdk-js-0.1.0.tar.gz`](dist/toutwaf-sdk-js-0.1.0.tar.gz) | `dc4f2652b723aad3…` |
| Joomla | 0.1.1 | tested | [`toutwaf-joomla-0.1.1.zip`](dist/toutwaf-joomla-0.1.1.zip) | `fff08d70c1ac3a8a…` |
| MediaWiki | 0.1.1 | tested | [`toutwaf-mediawiki-0.1.1.zip`](dist/toutwaf-mediawiki-0.1.1.zip) | `5b5c5434069f0093…` |
| Nextcloud | 0.1.1 | tested | [`toutwaf-nextcloud-0.1.1.zip`](dist/toutwaf-nextcloud-0.1.1.zip) | `8101dc0bf4107d34…` |
| nginx / OpenResty | 0.1.0 | tested | [`toutwaf-nginx-0.1.0.tar.gz`](dist/toutwaf-nginx-0.1.0.tar.gz) | `60f16ab8bcdeddc5…` |
| PHP SDK | 0.1.1 | tested | [`toutwaf-php-sdk-0.1.1.zip`](dist/toutwaf-php-sdk-0.1.1.zip) | `518f0a6d770e0bb5…` |
| phpBB | 0.1.1 | tested | [`toutwaf-phpbb-0.1.1.zip`](dist/toutwaf-phpbb-0.1.1.zip) | `8fc2b27d6e214438…` |
| PrestaShop | 0.1.1 | tested | [`toutwaf-prestashop-0.1.1.zip`](dist/toutwaf-prestashop-0.1.1.zip) | `1ad30e9d95094e0a…` |
| Python SDK and toutwaf command | 0.1.0 | tested | [`toutwaf-sdk-python-0.1.0.tar.gz`](dist/toutwaf-sdk-python-0.1.0.tar.gz) | `d1d738aaa9bbe3c5…` |
| Terraform (module using the restapi provider) | 0.1.0 | tested | [`toutwaf-terraform-0.1.0.tar.gz`](dist/toutwaf-terraform-0.1.0.tar.gz) | `cab8ffefcf1af1b9…` |
| Traefik / Caddy / HAProxy / Envoy | 0.1.0 | tested | [`toutwaf-proxies-0.1.0.tar.gz`](dist/toutwaf-proxies-0.1.0.tar.gz) | `87ab77ff01e230b5…` |
| Web panels: shared engine | 0.1.1 | tested | [`toutwaf-panel-core-0.1.1.tar.gz`](dist/toutwaf-panel-core-0.1.1.tar.gz) | `87902cdd2b8fa760…` |
| WordPress | 0.1.1 | tested | [`toutwaf-wordpress-0.1.1.zip`](dist/toutwaf-wordpress-0.1.1.zip) | `b198290d67ab706a…` |

#### Partial (19)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| Ajenti | 0.1.1 | partial | [`toutwaf-ajenti-0.1.1.tar.gz`](dist/toutwaf-ajenti-0.1.1.tar.gz) | `c4cc45179a8f6edf…` |
| Ansible (collection toutwaf.waf) | 0.1.1 | partial | [`toutwaf-ansible-0.1.1.tar.gz`](dist/toutwaf-ansible-0.1.1.tar.gz) | `5e4ced9fe17046b6…` |
| Cloudron | 0.1.1 | partial | [`toutwaf-cloudron-0.1.1.tar.gz`](dist/toutwaf-cloudron-0.1.1.tar.gz) | `eb0035d6b8697794…` |
| Continuous integration (GitHub Action and GitLab CI) | 0.1.0 | partial | [`toutwaf-ci-0.1.0.tar.gz`](dist/toutwaf-ci-0.1.0.tar.gz) | `dfc92f423ceeac1f…` |
| CyberPanel | 0.1.1 | partial | [`toutwaf-cyberpanel-0.1.1.tar.gz`](dist/toutwaf-cyberpanel-0.1.1.tar.gz) | `e57bbcedc56af3e9…` |
| Docker / Compose | 0.1.0 | partial | [`toutwaf-docker-0.1.0.tar.gz`](dist/toutwaf-docker-0.1.0.tar.gz) | `88410dbf880d04d3…` |
| Docker / Traefik / Caddy (labels) | 0.1.1 | partial | [`toutwaf-docker-labels-0.1.1.tar.gz`](dist/toutwaf-docker-labels-0.1.1.tar.gz) | `63b0992360322b75…` |
| Froxlor | 0.1.1 | partial | [`toutwaf-froxlor-0.1.1.tar.gz`](dist/toutwaf-froxlor-0.1.1.tar.gz) | `49463c4120886212…` |
| Helm (nginx / Traefik Ingress) | 0.1.0 | partial | [`toutwaf-helm-0.1.0.tar.gz`](dist/toutwaf-helm-0.1.0.tar.gz) | `2e3a3328e9e438bc…` |
| HestiaCP | 0.1.1 | partial | [`toutwaf-hestiacp-0.1.1.tar.gz`](dist/toutwaf-hestiacp-0.1.1.tar.gz) | `cdb2d0612f9232ea…` |
| ISPConfig 3 | 0.1.1 | partial | [`toutwaf-ispconfig-0.1.1.tar.gz`](dist/toutwaf-ispconfig-0.1.1.tar.gz) | `5615aa35f834de85…` |
| n8n community node | 0.1.0 | partial | [`toutwaf-n8n-node-0.1.0.tar.gz`](dist/toutwaf-n8n-node-0.1.0.tar.gz) | `9e232d7a48a15db3…` |
| Origin: real IP and lock-down | 0.1.1 | partial | [`toutwaf-origine-0.1.1.tar.gz`](dist/toutwaf-origine-0.1.1.tar.gz) | `87fd96980ce4780d…` |
| Portainer | 0.1.1 | partial | [`toutwaf-portainer-0.1.1.tar.gz`](dist/toutwaf-portainer-0.1.1.tar.gz) | `441c75f84efdf6a9…` |
| Prometheus and Grafana | 0.1.0 | partial | [`toutwaf-prometheus-grafana-0.1.0.zip`](dist/toutwaf-prometheus-grafana-0.1.0.zip) | `89e61d944c192579…` |
| Self-hosted PaaS: shared base | 0.1.1 | partial | [`toutwaf-paas-core-0.1.1.tar.gz`](dist/toutwaf-paas-core-0.1.1.tar.gz) | `79441d4cc5e24914…` |
| VestaCP | 0.1.1 | partial | [`toutwaf-vestacp-0.1.1.tar.gz`](dist/toutwaf-vestacp-0.1.1.tar.gz) | `3eab04efc422724c…` |
| Virtualmin / Webmin | 0.1.1 | partial | [`toutwaf-virtualmin-0.1.1.tar.gz`](dist/toutwaf-virtualmin-0.1.1.tar.gz) | `0d65fb53f9d404d0…` |
| WHMCS (simulated) | 0.1.1 | partial | [`toutwaf-whmcs-0.1.1.zip`](dist/toutwaf-whmcs-0.1.1.zip) | `63ce2d1f05804c8f…` |

#### Experimental (17)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| aaPanel (BT) | 0.1.1 | experimental | [`toutwaf-aapanel-0.1.1.tar.gz`](dist/toutwaf-aapanel-0.1.1.tar.gz) | `a1f6198ecb7565e0…` |
| CapRover | 0.1.1 | experimental | [`toutwaf-caprover-0.1.1.tar.gz`](dist/toutwaf-caprover-0.1.1.tar.gz) | `4cee08e6e0e8000a…` |
| CentOS Web Panel (CWP) | 0.1.1 | experimental | [`toutwaf-centos-web-panel-0.1.1.tar.gz`](dist/toutwaf-centos-web-panel-0.1.1.tar.gz) | `8afb2c2d015c7838…` |
| CloudPanel | 0.1.1 | experimental | [`toutwaf-cloudpanel-0.1.1.tar.gz`](dist/toutwaf-cloudpanel-0.1.1.tar.gz) | `a1bb24d962270123…` |
| Coolify | 0.1.1 | experimental | [`toutwaf-coolify-0.1.1.tar.gz`](dist/toutwaf-coolify-0.1.1.tar.gz) | `4d788bae258a460b…` |
| cPanel & WHM | 0.1.1 | experimental | [`toutwaf-cpanel-0.1.1.tar.gz`](dist/toutwaf-cpanel-0.1.1.tar.gz) | `0433e0ac6bcbb00a…` |
| DirectAdmin | 0.1.1 | experimental | [`toutwaf-directadmin-0.1.1.tar.gz`](dist/toutwaf-directadmin-0.1.1.tar.gz) | `7a498383eefc2ac3…` |
| Dokploy | 0.1.1 | experimental | [`toutwaf-dokploy-0.1.1.tar.gz`](dist/toutwaf-dokploy-0.1.1.tar.gz) | `ac04ef866a45f485…` |
| Easypanel | 0.1.1 | experimental | [`toutwaf-easypanel-0.1.1.tar.gz`](dist/toutwaf-easypanel-0.1.1.tar.gz) | `1edcd70de29bf7f4…` |
| FASTPANEL | 0.1.1 | experimental | [`toutwaf-fastpanel-0.1.1.tar.gz`](dist/toutwaf-fastpanel-0.1.1.tar.gz) | `6637dd2259400420…` |
| InterWorx | 0.1.1 | experimental | [`toutwaf-interworx-0.1.1.tar.gz`](dist/toutwaf-interworx-0.1.1.tar.gz) | `4dbaf9d98d0e148e…` |
| OPNsense (os-toutwaf plugin) | 0.1.1 | experimental | [`toutwaf-opnsense-0.1.1.tar.gz`](dist/toutwaf-opnsense-0.1.1.tar.gz) | `79a35adf11e61e43…` |
| pfSense (pfSense-pkg-toutwaf package) | 0.1.1 | experimental | [`toutwaf-pfsense-0.1.1.tar.gz`](dist/toutwaf-pfsense-0.1.1.tar.gz) | `d5b897a38ed8e9d3…` |
| Plesk | 0.1.1 | experimental | [`toutwaf-plesk-0.1.1.tar.gz`](dist/toutwaf-plesk-0.1.1.tar.gz) | `4a24809889efff25…` |
| SIEM (Elastic / OpenSearch, Graylog, Wazuh) | 0.1.0 | experimental | [`toutwaf-siem-0.1.0.tar.gz`](dist/toutwaf-siem-0.1.0.tar.gz) | `808c31a73c557ae9…` |
| Webuzo | 0.1.1 | experimental | [`toutwaf-webuzo-0.1.1.tar.gz`](dist/toutwaf-webuzo-0.1.1.tar.gz) | `252c554b0e0a11ff…` |
| Zabbix | 0.1.0 | experimental | [`toutwaf-zabbix-0.1.0.tar.gz`](dist/toutwaf-zabbix-0.1.0.tar.gz) | `510b3328d1882d4b…` |

Full hashes are in `dist/SHA256SUMS` and `MODULES.json` (id, version, badge, file, sha256, size).

### What the badges mean

- **tested**: tried end to end against the real target software (version stated in the module) and against ToutWAF 0.8.0 or a faithful simulation of its API.
- **partial**: only part of it could be tried for real; the rest is checked by static tests or against a simulation.
- **experimental**: written from the target software's documentation, not tried against it; test it yourself before any production use.

Each module ships a `module.json` that lists exactly what was tested (`tested_with`) and what was not (`not_tested`).

### Verify a download

`dist/SHA256SUMS` lists the 52 archives; `dist/SHA256SUMS.sig` is the Ed25519 signature (base64, 64 bytes) of that exact file, made with the ToutWAF release key (key id `c60cbb7d62ea7c7e`, raw public key in base64: `Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=`). It is the same key as the ToutWAF releases; take it from the installer script or from your vendor rather than from this page. The commands above work for any module: replace the file name.

### Honest limits

- Versions 0.1.x: first publications, expect defects (0.1.1 fixes those found by a security review, not necessarily the next ones). "partial" and "experimental" modules must not go to production without your own tests.
- The signature covers the checksum list, not `README.md` and `MODULES.json`, which are conveniences.
- Archives are reproducible (same content, same bytes) but the modules are not yet in the official registries (WordPress.org, Packagist, npm, PyPI, Terraform Registry, etc.): install from these archives.
- Third-party integrations move; the platform and version tried are stated in each `module.json`.
