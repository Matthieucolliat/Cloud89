# Matrice des flux de Cloud89

Tout flux absent de ce tableau est interdit. Les plages : front 10.89.0.0/24,
stockage 10.89.1.0/24, paas 10.89.2.0/24, tenants 10.89.128.0/17 (un /24 par tenant).

## Flux autorisés

| # | Source | Destination | Port | Justification | Qui l'autorise |
|---|---|---|---|---|---|
| F1 | Client (Internet) | Caddy | 443/tcp (80 redirige vers 443) | Accès public aux fronts, aux backs et au S3 | Cloud89 |
| F2 | Caddy | NGINX (front mutualisé) | 8080/tcp | Servir le front d'un tenant (`/ui/`) | Cloud89 |
| F3 | Caddy | Back du tenant | 5001/tcp | Répartir les requêtes `/back/` entre ses instances | Cloud89 |
| F4 | Caddy | Garage | 3900/tcp | Relayer l'API S3 | Cloud89 |
| F5 | Back du tenant | Sa base | 5432/tcp | Persistance de ses données | Cloud89 ouvre, le tenant utilise |
| F6 | Back du tenant | Caddy (`s3.cloud89.internal`) | 443/tcp | Ses fichiers dans ses buckets, en HTTPS | Cloud89 ouvre, le tenant utilise |
| F7 | Tenant | Endpoint SSH de la VM | 22/tcp | Demandes au plan de contrôle, authentifiées par clé | Cloud89 |
| F8 | Plan de contrôle | Moteur Docker | socket unix | Créer et piloter les ressources | Cloud89 |

## Flux explicitement interdits

| # | Source | Destination | Pourquoi c'est interdit | Mécanisme |
|---|---|---|---|---|
| I1 | Back de tenant1 | Base de tenant2 (par nom ou par adresse) | Cloisonnement entre tenants | Réseaux distincts : le nom ne se résout pas, aucune route |
| I2 | Back de tenant2 | Base de tenant1 | Idem, testé depuis le voisin | Idem |
| I3 | Back d'un tenant | Back de l'autre tenant | Cloisonnement entre tenants | Réseaux distincts |
| I4 | Back d'un tenant | Site d'un autre tenant **via Caddy** | Caddy est dans les deux réseaux : ce serait un pont | Caddy refuse à 10.89.128.0/17 tout site autre que le S3 (403) |
| I5 | Back d'un tenant | Garage en direct | Le stockage ne se joint que par son point d'accès | Garage n'est pas sur les réseaux de tenants |
| I6 | Back d'un tenant | NGINX en direct | Aucun besoin | NGINX n'est pas sur les réseaux de tenants |
| I7 | NGINX | Back d'un tenant | Le service partagé ne touche jamais la zone d'un tenant | NGINX n'est que sur le réseau paas |
| I8 | Back, base, NGINX | Internet | Rien à y faire à l'exécution, et empêche l'exfiltration | Réseaux `internal` : pas de route par défaut |
| I9 | Client | Base, back, NGINX ou Garage en direct | Tout passe par le point d'entrée | Aucun port publié hors de 80 et 443 |
| I10 | Tenant (SSH) | Tunnel vers un réseau interne | L'endpoint n'est pas une porte dérobée | `DisableForwarding yes` |
| I11 | Tenant | Moteur Docker | Accès au moteur = root sur l'hôte | Pas dans le groupe docker, commande imposée |

## Limites
- Un réseau Docker n'a pas d'équivalent des groupes de sécurité : tous ses membres se joignent sur tous
  les ports. À l'intérieur de la zone d'un tenant, le back et la base ne sont pas filtrés par port.
- Il n'existe pas de flow logs : les flux refusés ne sont pas journalisés au niveau réseau.
- Le blocage anti-pivot dans Caddy est applicatif : il repose sur la configuration de Caddy, pas sur le réseau.
