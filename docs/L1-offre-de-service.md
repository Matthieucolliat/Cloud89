# L1 — Offre de service de Cloud89

**Nomenclature unique** : `<ressource>.<tenant>.<service>.cloud89.<zone>`, zone `localhost` pour ce qui est
public (via Caddy), `internal` pour ce qui ne se joint que depuis le réseau du tenant. Un tenant a un seul
nom d'hôte public, `<tenant>.cloud89.localhost`, dont `/ui/` et `/back/` sont deux chemins.
Prévisible : tout se déduit du nom du tenant et de la ressource. Sans collision : noms de tenants en
`[a-z0-9]{1,20}` (sans tiret), noms de ressources en `[a-z0-9-]{1,30}`, unicité garantie par le plan de
contrôle, noms réservés (`admin`, `cloud89`, `s3`, `front`, `storage`, `paas`).

| Service | Ce qui est fourni | Point d'accès | Unité de consommation | Quota par défaut | Ce qui est refusé |
|---|---|---|---|---|---|
| **Front (PaaS)** | Hébergement de fichiers statiques sur un NGINX mutualisé, en HTTPS | `https://<tenant>.cloud89.localhost/ui/` | un site par tenant | 50 Mo par publication | liens symboliques, chemins absolus ou `..`, archive sans `index.html` |
| **Back (CaaS)** | Exécution de l'image du tenant, répartie par Caddy, redémarrée en cas de panne | `https://<tenant>.cloud89.localhost/back/` | instance (0,25 CPU, 256 Mo) | 2 instances (max 4), image ≤ 600 Mo | image dont le nom ne commence pas par `<tenant>/` ; root, capabilities, ports publiés (imposés par Cloud89) |
| **Base (PaaS)** | PostgreSQL 17 administré : mot de passe généré, sauvegardes, restauration, redimensionnement | `<base>.<tenant>.db.cloud89.internal:5432`, utilisateur `app` | instance (CPU, mémoire) | 0,5 CPU, 512 Mo ; jusqu'à 2 CPU, 2 Go | accès super-utilisateur, accès depuis hors du réseau du tenant |
| **Stockage (S3)** | API compatible S3, une identité par tenant | `https://s3.cloud89.localhost` (`s3.cloud89.internal` depuis le back), bucket `<tenant>-<nom>` | bucket | pas de quota de volume (limite) | création de bucket par le tenant, accès aux buckets d'un autre tenant |

Toutes les demandes passent par l'endpoint : `ssh <tenant>@cloud89 <action>`, authentifié par clé ed25519.
Contrat CaaS : l'image écoute sur le port fourni (`PORT=5001`) et lit sa configuration dans les variables
`PGHOST`, `PGUSER`, `PGDATABASE`, `PGPASSWORD_FILE`, `S3_ENDPOINT`, `S3_BUCKET`, `S3_CREDENTIALS_FILE`.

## Engagements

| Engagement | Valeur | Ce qui le justifie (mesuré le 01/12/2026) |
|---|---|---|
| **Disponibilité** | 99 % par mois, hors maintenance (≈ 7 h 18 d'arrêt) | un seul hôte : aucune redondance au-delà de l'instance |
| **Perte d'une instance du back** | aucune erreur visible | 100 requêtes sur 100 réussies pendant l'arrêt brutal d'une instance |
| **RPO** (perte de données maximale) | 15 minutes | sauvegarde automatique toutes les 15 min (minuteur systemd) |
| **RTO** (remise en service d'une base) | 5 minutes à partir de la décision de restaurer | restauration complète mesurée en 2,6 s, plus téléchargement et intervention |
| **Redimensionnement d'une base** | interruption inférieure à 10 s | 2,4 s mesurées |
| **Fenêtre de maintenance** | le mardi de 22 h à 23 h, annoncée 48 h avant | mises à jour de l'hôte et des images |

**Explicitement exclu** : la perte de l'hôte ou de son disque (les deux copies de sauvegarde sont sur le même
hôte) ; le contenu et les vulnérabilités des images et du code des tenants ; les données effacées ou corrompues
par le tenant lui-même au-delà du RPO ; la confidentialité vis-à-vis de l'opérateur (données non chiffrées au
repos, lisibles par qui administre le moteur Docker) ; toute garantie de performance.
