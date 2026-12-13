# ToutWAF : modules d'intégration / integration modules

*Français d'abord, English below.*

## Français

Cette branche `modules` du dépôt public publie les **modules d'intégration** de ToutWAF (plugins, SDK, panels d'hébergement, distributions pare-feu, modules d'infrastructure) en version 0.1.0, avec leurs sommes de contrôle signées. Elle ne contient pas le produit : pour ToutWAF lui-même, voir la branche `main`. Les pages de présentation et les tutoriels sont sur le site, section Modules (menu Store).

Tous les modules demandent ToutWAF 0.8.0 ou plus récent et sont sous licence MIT (voir `LICENSE`, licence provisoire : le choix définitif appartient au propriétaire du projet).

### Modules

#### Testés (16)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| Drupal | 0.1.0 | testé | [`toutwaf-drupal-0.1.0.zip`](dist/toutwaf-drupal-0.1.0.zip) | `400fa5178065246d…` |
| fail2ban | 0.1.0 | testé | [`toutwaf-fail2ban-0.1.0.tar.gz`](dist/toutwaf-fail2ban-0.1.0.tar.gz) | `a855cc3d2bab76e5…` |
| Intégration Home Assistant | 0.1.0 | testé | [`toutwaf-homeassistant-0.1.0.zip`](dist/toutwaf-homeassistant-0.1.0.zip) | `ef050ec91db262e4…` |
| Joomla | 0.1.0 | testé | [`toutwaf-joomla-0.1.0.zip`](dist/toutwaf-joomla-0.1.0.zip) | `849297a5490ce99c…` |
| MediaWiki | 0.1.0 | testé | [`toutwaf-mediawiki-0.1.0.zip`](dist/toutwaf-mediawiki-0.1.0.zip) | `4ea4295dc110b47c…` |
| Nextcloud | 0.1.0 | testé | [`toutwaf-nextcloud-0.1.0.zip`](dist/toutwaf-nextcloud-0.1.0.zip) | `486694e4bae6e433…` |
| nginx / OpenResty | 0.1.0 | testé | [`toutwaf-nginx-0.1.0.tar.gz`](dist/toutwaf-nginx-0.1.0.tar.gz) | `60f16ab8bcdeddc5…` |
| Panels web : moteur commun | 0.1.0 | testé | [`toutwaf-panel-core-0.1.0.tar.gz`](dist/toutwaf-panel-core-0.1.0.tar.gz) | `ff17841b24ec7c2f…` |
| SDK PHP | 0.1.0 | testé | [`toutwaf-php-sdk-0.1.0.zip`](dist/toutwaf-php-sdk-0.1.0.zip) | `dda53722bc0623d3…` |
| phpBB | 0.1.0 | testé | [`toutwaf-phpbb-0.1.0.zip`](dist/toutwaf-phpbb-0.1.0.zip) | `1285807c9c89cc85…` |
| PrestaShop | 0.1.0 | testé | [`toutwaf-prestashop-0.1.0.zip`](dist/toutwaf-prestashop-0.1.0.zip) | `f0a514125627aa6e…` |
| Traefik / Caddy / HAProxy / Envoy | 0.1.0 | testé | [`toutwaf-proxies-0.1.0.tar.gz`](dist/toutwaf-proxies-0.1.0.tar.gz) | `87ab77ff01e230b5…` |
| SDK JavaScript / TypeScript (@toutwaf/client) | 0.1.0 | testé | [`toutwaf-sdk-js-0.1.0.tar.gz`](dist/toutwaf-sdk-js-0.1.0.tar.gz) | `dc4f2652b723aad3…` |
| SDK Python et commande toutwaf | 0.1.0 | testé | [`toutwaf-sdk-python-0.1.0.tar.gz`](dist/toutwaf-sdk-python-0.1.0.tar.gz) | `d1d738aaa9bbe3c5…` |
| Terraform (module avec le fournisseur restapi) | 0.1.0 | testé | [`toutwaf-terraform-0.1.0.tar.gz`](dist/toutwaf-terraform-0.1.0.tar.gz) | `cab8ffefcf1af1b9…` |
| WordPress | 0.1.0 | testé | [`toutwaf-wordpress-0.1.0.zip`](dist/toutwaf-wordpress-0.1.0.zip) | `e3413f7b645ae407…` |

#### Partiels (12)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| Ansible (collection toutwaf.waf) | 0.1.0 | partiel | [`toutwaf-ansible-0.1.0.tar.gz`](dist/toutwaf-ansible-0.1.0.tar.gz) | `e6951f1b57921099…` |
| Intégration continue (GitHub Action et GitLab CI) | 0.1.0 | partiel | [`toutwaf-ci-0.1.0.tar.gz`](dist/toutwaf-ci-0.1.0.tar.gz) | `dfc92f423ceeac1f…` |
| Docker / Compose | 0.1.0 | partiel | [`toutwaf-docker-0.1.0.tar.gz`](dist/toutwaf-docker-0.1.0.tar.gz) | `88410dbf880d04d3…` |
| Froxlor | 0.1.0 | partiel | [`toutwaf-froxlor-0.1.0.tar.gz`](dist/toutwaf-froxlor-0.1.0.tar.gz) | `ef864847dc33daed…` |
| Helm (Ingress nginx / Traefik) | 0.1.0 | partiel | [`toutwaf-helm-0.1.0.tar.gz`](dist/toutwaf-helm-0.1.0.tar.gz) | `2e3a3328e9e438bc…` |
| HestiaCP | 0.1.0 | partiel | [`toutwaf-hestiacp-0.1.0.tar.gz`](dist/toutwaf-hestiacp-0.1.0.tar.gz) | `c228e8c6d963f0d7…` |
| ISPConfig 3 | 0.1.0 | partiel | [`toutwaf-ispconfig-0.1.0.tar.gz`](dist/toutwaf-ispconfig-0.1.0.tar.gz) | `63303f09d96949ca…` |
| Nœud communautaire n8n | 0.1.0 | partiel | [`toutwaf-n8n-node-0.1.0.tar.gz`](dist/toutwaf-n8n-node-0.1.0.tar.gz) | `9e232d7a48a15db3…` |
| Origine : IP réelle et verrouillage | 0.1.0 | partiel | [`toutwaf-origine-0.1.0.tar.gz`](dist/toutwaf-origine-0.1.0.tar.gz) | `090fbb283f4c3180…` |
| Prometheus et Grafana | 0.1.0 | partiel | [`toutwaf-prometheus-grafana-0.1.0.zip`](dist/toutwaf-prometheus-grafana-0.1.0.zip) | `89e61d944c192579…` |
| Virtualmin / Webmin | 0.1.0 | partiel | [`toutwaf-virtualmin-0.1.0.tar.gz`](dist/toutwaf-virtualmin-0.1.0.tar.gz) | `ae0f2b733709ce27…` |
| WHMCS (simulé) | 0.1.0 | partiel | [`toutwaf-whmcs-0.1.0.zip`](dist/toutwaf-whmcs-0.1.0.zip) | `0c9fe48e1b5ab2fe…` |

#### Expérimentaux (8)

| Module | Version | Badge | Fichier | SHA-256 |
|---|---|---|---|---|
| aaPanel (BT) | 0.1.0 | expérimental | [`toutwaf-aapanel-0.1.0.tar.gz`](dist/toutwaf-aapanel-0.1.0.tar.gz) | `194254846204774f…` |
| CloudPanel | 0.1.0 | expérimental | [`toutwaf-cloudpanel-0.1.0.tar.gz`](dist/toutwaf-cloudpanel-0.1.0.tar.gz) | `139665f8ef9aa918…` |
| cPanel & WHM | 0.1.0 | expérimental | [`toutwaf-cpanel-0.1.0.tar.gz`](dist/toutwaf-cpanel-0.1.0.tar.gz) | `73c2fabf3cd7f241…` |
| DirectAdmin | 0.1.0 | expérimental | [`toutwaf-directadmin-0.1.0.tar.gz`](dist/toutwaf-directadmin-0.1.0.tar.gz) | `3df445e9ff858ef4…` |
| OPNsense (plugin os-toutwaf) | 0.1.0 | expérimental | [`toutwaf-opnsense-0.1.0.tar.gz`](dist/toutwaf-opnsense-0.1.0.tar.gz) | `7ddbab01b6ae8a22…` |
| pfSense (paquet pfSense-pkg-toutwaf) | 0.1.0 | expérimental | [`toutwaf-pfsense-0.1.0.tar.gz`](dist/toutwaf-pfsense-0.1.0.tar.gz) | `dbf1871c8fe75bf0…` |
| SIEM (Elastic / OpenSearch, Graylog, Wazuh) | 0.1.0 | expérimental | [`toutwaf-siem-0.1.0.tar.gz`](dist/toutwaf-siem-0.1.0.tar.gz) | `808c31a73c557ae9…` |
| Zabbix | 0.1.0 | expérimental | [`toutwaf-zabbix-0.1.0.tar.gz`](dist/toutwaf-zabbix-0.1.0.tar.gz) | `510b3328d1882d4b…` |

Les empreintes complètes sont dans `dist/SHA256SUMS` et `MODULES.json` (id, version, badge, fichier, sha256, taille).

### Ce que signifient les badges

- **testé** : essayé de bout en bout contre le logiciel réel visé (version indiquée dans le module) et contre ToutWAF 0.8.0 ou une simulation fidèle de son API.
- **partiel** : une partie seulement a pu être essayée pour de vrai ; le reste est vérifié par des tests statiques ou contre une simulation.
- **expérimental** : écrit d'après la documentation du logiciel visé, non essayé contre ce logiciel ; à tester chez vous avant toute production.

Chaque module contient un fichier `module.json` qui liste précisément ce qui a été testé (`tested_with`) et ce qui ne l'a pas été (`not_tested`).

### Vérifier un téléchargement

`dist/SHA256SUMS` liste les 36 archives ; `dist/SHA256SUMS.sig` est la signature Ed25519 (base64, 64 octets) de ce fichier exact, faite avec la clé de publication de ToutWAF (identifiant `c60cbb7d62ea7c7e`, clé publique brute en base64 : `Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=`). C'est la même clé que celle des versions de ToutWAF ; prenez-la dans le script d'installation ou auprès de votre fournisseur plutôt que dans cette page.

```sh
R=https://raw.githubusercontent.com/qu3ntin01/toutwaf/modules/dist
curl -fsSLO "$R/SHA256SUMS" -O "$R/SHA256SUMS.sig" -O "$R/toutwaf-nginx-0.1.0.tar.gz"
sha256sum --ignore-missing -c SHA256SUMS      # toutwaf-nginx-0.1.0.tar.gz: OK
{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; echo 'Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=' | base64 -d; } | openssl pkey -pubin -inform DER -out release.pem
base64 -d SHA256SUMS.sig > sig.bin
openssl pkeyutl -verify -pubin -inkey release.pem -rawin -in SHA256SUMS -sigfile sig.bin   # "Signature Verified Successfully"
```

### Limites, en toute honnêteté

- Version 0.1.0 : premières publications, des défauts sont probables. Les modules « partiel » et « expérimental » ne doivent pas être mis en production sans vos propres essais.
- La signature couvre la liste des empreintes, pas les fichiers `README.md` et `MODULES.json`, qui sont des commodités.
- Les archives sont reproductibles (même contenu, mêmes octets) mais les modules ne sont pas encore publiés dans les registres officiels (WordPress.org, Packagist, npm, PyPI, Terraform Registry, etc.) : on installe depuis ces archives.
- Les intégrations tierces évoluent ; la plateforme et la version essayées sont indiquées dans chaque `module.json`.

## English

This `modules` branch of the public repository publishes the ToutWAF **integration modules** (plugins, SDKs, hosting panels, firewall distributions, infrastructure modules) at version 0.1.0, with signed checksums. It does not hold the product itself: see the `main` branch for ToutWAF. The presentation pages and tutorials are on the website, Modules section (Store menu).

Every module needs ToutWAF 0.8.0 or later and is licensed MIT (see `LICENSE`; provisional: the final choice belongs to the project owner).

### Modules

#### Tested (16)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| Drupal | 0.1.0 | tested | [`toutwaf-drupal-0.1.0.zip`](dist/toutwaf-drupal-0.1.0.zip) | `400fa5178065246d…` |
| fail2ban | 0.1.0 | tested | [`toutwaf-fail2ban-0.1.0.tar.gz`](dist/toutwaf-fail2ban-0.1.0.tar.gz) | `a855cc3d2bab76e5…` |
| Home Assistant integration | 0.1.0 | tested | [`toutwaf-homeassistant-0.1.0.zip`](dist/toutwaf-homeassistant-0.1.0.zip) | `ef050ec91db262e4…` |
| Joomla | 0.1.0 | tested | [`toutwaf-joomla-0.1.0.zip`](dist/toutwaf-joomla-0.1.0.zip) | `849297a5490ce99c…` |
| MediaWiki | 0.1.0 | tested | [`toutwaf-mediawiki-0.1.0.zip`](dist/toutwaf-mediawiki-0.1.0.zip) | `4ea4295dc110b47c…` |
| Nextcloud | 0.1.0 | tested | [`toutwaf-nextcloud-0.1.0.zip`](dist/toutwaf-nextcloud-0.1.0.zip) | `486694e4bae6e433…` |
| nginx / OpenResty | 0.1.0 | tested | [`toutwaf-nginx-0.1.0.tar.gz`](dist/toutwaf-nginx-0.1.0.tar.gz) | `60f16ab8bcdeddc5…` |
| Web panels: shared engine | 0.1.0 | tested | [`toutwaf-panel-core-0.1.0.tar.gz`](dist/toutwaf-panel-core-0.1.0.tar.gz) | `ff17841b24ec7c2f…` |
| PHP SDK | 0.1.0 | tested | [`toutwaf-php-sdk-0.1.0.zip`](dist/toutwaf-php-sdk-0.1.0.zip) | `dda53722bc0623d3…` |
| phpBB | 0.1.0 | tested | [`toutwaf-phpbb-0.1.0.zip`](dist/toutwaf-phpbb-0.1.0.zip) | `1285807c9c89cc85…` |
| PrestaShop | 0.1.0 | tested | [`toutwaf-prestashop-0.1.0.zip`](dist/toutwaf-prestashop-0.1.0.zip) | `f0a514125627aa6e…` |
| Traefik / Caddy / HAProxy / Envoy | 0.1.0 | tested | [`toutwaf-proxies-0.1.0.tar.gz`](dist/toutwaf-proxies-0.1.0.tar.gz) | `87ab77ff01e230b5…` |
| JavaScript / TypeScript SDK (@toutwaf/client) | 0.1.0 | tested | [`toutwaf-sdk-js-0.1.0.tar.gz`](dist/toutwaf-sdk-js-0.1.0.tar.gz) | `dc4f2652b723aad3…` |
| Python SDK and toutwaf command | 0.1.0 | tested | [`toutwaf-sdk-python-0.1.0.tar.gz`](dist/toutwaf-sdk-python-0.1.0.tar.gz) | `d1d738aaa9bbe3c5…` |
| Terraform (module using the restapi provider) | 0.1.0 | tested | [`toutwaf-terraform-0.1.0.tar.gz`](dist/toutwaf-terraform-0.1.0.tar.gz) | `cab8ffefcf1af1b9…` |
| WordPress | 0.1.0 | tested | [`toutwaf-wordpress-0.1.0.zip`](dist/toutwaf-wordpress-0.1.0.zip) | `e3413f7b645ae407…` |

#### Partial (12)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| Ansible (collection toutwaf.waf) | 0.1.0 | partial | [`toutwaf-ansible-0.1.0.tar.gz`](dist/toutwaf-ansible-0.1.0.tar.gz) | `e6951f1b57921099…` |
| Continuous integration (GitHub Action and GitLab CI) | 0.1.0 | partial | [`toutwaf-ci-0.1.0.tar.gz`](dist/toutwaf-ci-0.1.0.tar.gz) | `dfc92f423ceeac1f…` |
| Docker / Compose | 0.1.0 | partial | [`toutwaf-docker-0.1.0.tar.gz`](dist/toutwaf-docker-0.1.0.tar.gz) | `88410dbf880d04d3…` |
| Froxlor | 0.1.0 | partial | [`toutwaf-froxlor-0.1.0.tar.gz`](dist/toutwaf-froxlor-0.1.0.tar.gz) | `ef864847dc33daed…` |
| Helm (nginx / Traefik Ingress) | 0.1.0 | partial | [`toutwaf-helm-0.1.0.tar.gz`](dist/toutwaf-helm-0.1.0.tar.gz) | `2e3a3328e9e438bc…` |
| HestiaCP | 0.1.0 | partial | [`toutwaf-hestiacp-0.1.0.tar.gz`](dist/toutwaf-hestiacp-0.1.0.tar.gz) | `c228e8c6d963f0d7…` |
| ISPConfig 3 | 0.1.0 | partial | [`toutwaf-ispconfig-0.1.0.tar.gz`](dist/toutwaf-ispconfig-0.1.0.tar.gz) | `63303f09d96949ca…` |
| n8n community node | 0.1.0 | partial | [`toutwaf-n8n-node-0.1.0.tar.gz`](dist/toutwaf-n8n-node-0.1.0.tar.gz) | `9e232d7a48a15db3…` |
| Origin: real IP and lock-down | 0.1.0 | partial | [`toutwaf-origine-0.1.0.tar.gz`](dist/toutwaf-origine-0.1.0.tar.gz) | `090fbb283f4c3180…` |
| Prometheus and Grafana | 0.1.0 | partial | [`toutwaf-prometheus-grafana-0.1.0.zip`](dist/toutwaf-prometheus-grafana-0.1.0.zip) | `89e61d944c192579…` |
| Virtualmin / Webmin | 0.1.0 | partial | [`toutwaf-virtualmin-0.1.0.tar.gz`](dist/toutwaf-virtualmin-0.1.0.tar.gz) | `ae0f2b733709ce27…` |
| WHMCS (simulated) | 0.1.0 | partial | [`toutwaf-whmcs-0.1.0.zip`](dist/toutwaf-whmcs-0.1.0.zip) | `0c9fe48e1b5ab2fe…` |

#### Experimental (8)

| Module | Version | Badge | File | SHA-256 |
|---|---|---|---|---|
| aaPanel (BT) | 0.1.0 | experimental | [`toutwaf-aapanel-0.1.0.tar.gz`](dist/toutwaf-aapanel-0.1.0.tar.gz) | `194254846204774f…` |
| CloudPanel | 0.1.0 | experimental | [`toutwaf-cloudpanel-0.1.0.tar.gz`](dist/toutwaf-cloudpanel-0.1.0.tar.gz) | `139665f8ef9aa918…` |
| cPanel & WHM | 0.1.0 | experimental | [`toutwaf-cpanel-0.1.0.tar.gz`](dist/toutwaf-cpanel-0.1.0.tar.gz) | `73c2fabf3cd7f241…` |
| DirectAdmin | 0.1.0 | experimental | [`toutwaf-directadmin-0.1.0.tar.gz`](dist/toutwaf-directadmin-0.1.0.tar.gz) | `3df445e9ff858ef4…` |
| OPNsense (os-toutwaf plugin) | 0.1.0 | experimental | [`toutwaf-opnsense-0.1.0.tar.gz`](dist/toutwaf-opnsense-0.1.0.tar.gz) | `7ddbab01b6ae8a22…` |
| pfSense (pfSense-pkg-toutwaf package) | 0.1.0 | experimental | [`toutwaf-pfsense-0.1.0.tar.gz`](dist/toutwaf-pfsense-0.1.0.tar.gz) | `dbf1871c8fe75bf0…` |
| SIEM (Elastic / OpenSearch, Graylog, Wazuh) | 0.1.0 | experimental | [`toutwaf-siem-0.1.0.tar.gz`](dist/toutwaf-siem-0.1.0.tar.gz) | `808c31a73c557ae9…` |
| Zabbix | 0.1.0 | experimental | [`toutwaf-zabbix-0.1.0.tar.gz`](dist/toutwaf-zabbix-0.1.0.tar.gz) | `510b3328d1882d4b…` |

Full hashes are in `dist/SHA256SUMS` and `MODULES.json` (id, version, badge, file, sha256, size).

### What the badges mean

- **tested**: tried end to end against the real target software (version stated in the module) and against ToutWAF 0.8.0 or a faithful simulation of its API.
- **partial**: only part of it could be tried for real; the rest is checked by static tests or against a simulation.
- **experimental**: written from the target software's documentation, not tried against it; test it yourself before any production use.

Each module ships a `module.json` that lists exactly what was tested (`tested_with`) and what was not (`not_tested`).

### Verify a download

`dist/SHA256SUMS` lists the 36 archives; `dist/SHA256SUMS.sig` is the Ed25519 signature (base64, 64 bytes) of that exact file, made with the ToutWAF release key (key id `c60cbb7d62ea7c7e`, raw public key in base64: `Zq9p5BMt2a0gCCXyU5RKdtn/tGYYq7d3gY0JQHoL2bs=`). It is the same key as the ToutWAF releases; take it from the installer script or from your vendor rather than from this page. The commands above work for any module: replace the file name.

### Honest limits

- Version 0.1.0: first publications, expect defects. "partial" and "experimental" modules must not go to production without your own tests.
- The signature covers the checksum list, not `README.md` and `MODULES.json`, which are conveniences.
- Archives are reproducible (same content, same bytes) but the modules are not yet in the official registries (WordPress.org, Packagist, npm, PyPI, Terraform Registry, etc.): install from these archives.
- Third-party integrations move; the platform and version tried are stated in each `module.json`.
