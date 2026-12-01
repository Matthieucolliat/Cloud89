# Cloud89 — un mini cloud privé multi-tenant

Projet du module CYB303 (École 89). Cloud89 est un fournisseur de cloud qui n'a qu'un serveur :
une VM Ubuntu Server 26.04 LTS sous Hyper-V (4 vCPU, 8 Go fixes). Il héberge deux tenants,
`tenant1` et `tenant2`, et leur vend quatre services, tous construits avec Docker.

| Service | Modèle | Brique | Point d'accès |
|---|---|---|---|
| Front statique mutualisé | PaaS | NGINX | `https://<tenant>.cloud89.localhost/ui/` |
| Back de l'application | CaaS | image Node fournie par le tenant | `https://<tenant>.cloud89.localhost/back/` |
| Base de données | PaaS (DBaaS) | PostgreSQL 17 | `<base>.<tenant>.db.cloud89.internal:5432` |
| Stockage objet | stockage managé | Garage (S3) | `https://s3.cloud89.localhost`, bucket `<tenant>-<nom>` |

Le point d'entrée unique est Caddy (ports 80 et 443 seulement). Les tenants passent leurs
demandes par SSH : `ssh <tenant>@cloud89 <action>`, authentifiés par leur clé.

## Arborescence

| Chemin | Contenu |
|---|---|
| `docker-compose.yml` | le socle partagé : Caddy, Garage, NGINX, réseaux du socle |
| `caddy/`, `nginx/`, `garage/` | configuration des briques du socle |
| `bin/cloud89` et `bin/lib/` | le plan de contrôle (un fichier par service) |
| `bin/cloud89-gateway` | l'endpoint SSH des tenants |
| `bin/cloud89-account` | création des comptes SSH (installé en root dans `/usr/local/sbin`) |
| `bin/cloud89-status` | l'état de la plateforme en une commande |
| `tests/` | test des flux, client S3 de test |
| `exemple-tenant/` | le code **des tenants** : front, back (Dockerfile multi-étapes), CLI `c89` |
| `docs/` | L1, L2, L3, architecture, matrice des flux, preuves, déclaration IA, démo |
| `docs/config-systeme/` | copie de la configuration système (sshd, sudo, systemd) |

L'état d'exécution (secrets, journaux, sauvegardes, routes, fichiers des tenants) est dans
`/srv/cloud89`, hors du dépôt.

## Documents

- [L1 — Offre de service](docs/L1-offre-de-service.md)
- [L2 — Matrice de responsabilité partagée](docs/L2-responsabilite-partagee.md)
- [L3 — Compte rendu d'incident](docs/L3-compte-rendu-incident.md)
- [Architecture](docs/architecture.md) · [Matrice des flux](docs/matrice-flux.md)
- [Preuves EX-01 à EX-11](docs/preuves/)
- [Runbook d'incident](docs/runbook-incident.md) · [Déroulé de la démonstration](docs/demo.md)
- [Déclaration d'usage de l'IA](docs/ia.md)
