# Architecture de Cloud89

Une VM Ubuntu Server 26.04 LTS sur Hyper-V (type 1), 4 vCPU et 8 Go fixes, porte toute la plateforme.
Toutes les ressources des tenants sont créées par le plan de contrôle, jamais à la main.

```mermaid
flowchart TB
    T1C["Client tenant1<br/>CLI c89, navigateur, AWS CLI"]
    T2C["Client tenant2"]
    INET(("Internet"))

    subgraph VM["VM cloud89 — Ubuntu 26.04, Hyper-V, 4 vCPU, 8 Go"]
        SSH["sshd :22<br/>ForceCommand → cloud89-gateway"]
        subgraph CP["Plan de contrôle (hôte)"]
            CTL["bin/cloud89<br/>identité, autorisation,<br/>journal, verrou"]
            DOCK[("Moteur Docker")]
            STATE[("/srv/cloud89<br/>secrets 700, journal,<br/>sauvegardes, routes, www")]
            TIMER["minuteur systemd<br/>sauvegarde /15 min"]
        end
        subgraph FRONT["front 10.89.0.0/24"]
            CADDY["Caddy 2 — LB, TLS (CA interne)<br/>:80 → :443 publiés<br/>bloque 10.89.128.0/17 hors S3"]
        end
        subgraph PAAS["paas 10.89.2.0/24 (internal)"]
            NGINX["NGINX :8080<br/>front mutualisé<br/>/srv/www/&lt;tenant&gt; d'après l'hôte"]
        end
        subgraph STO["storage 10.89.1.0/24 (internal)"]
            GAR["Garage v2.5.0 :3900<br/>une clé par tenant"]
        end
        subgraph Z1["tenant1 10.89.128.0/24 (internal)"]
            B1["back-1, back-2 :5001<br/>uid 10001, lecture seule"]
            D1[("main.tenant1.db.cloud89.internal :5432")]
        end
        subgraph Z2["tenant2 10.89.129.0/24 (internal)"]
            B2["back-1, back-2 :5001"]
            D2[("main.tenant2.db.cloud89.internal :5432")]
        end
    end

    T1C -- "F1 HTTPS :443" --> CADDY
    T2C -- "F1 HTTPS :443" --> CADDY
    T1C -- "F7 SSH :22, clé" --> SSH
    SSH --> CTL
    CTL -- "F8 socket" --> DOCK
    CTL --> STATE
    TIMER --> CTL
    CADDY -- "F2 /ui → :8080" --> NGINX
    CADDY -- "F3 /back → :5001" --> B1
    CADDY -- "F3" --> B2
    CADDY -- "F4 :3900" --> GAR
    B1 -- "F5 :5432" --> D1
    B2 -- "F5 :5432" --> D2
    B1 -- "F6 HTTPS s3.cloud89.internal" --> CADDY

    B1 -. "I1 interdit" .-x D2
    B2 -. "I4 pivot via Caddy : 403" .-x B1
    B1 -. "I8 interdit" .-x INET
```

## Acteurs et rôles

| Acteur | Rôle | Accès |
|---|---|---|
| Tenant (tenant1, tenant2) | client : publie son front, fournit son image, utilise sa base et son stockage | HTTPS via Caddy ; SSH vers l'endpoint, une seule commande possible |
| Opérateur Cloud89 (`matt`) | administre la plateforme, membre du groupe docker | SSH complet, `cloud89 --as admin` |
| Plan de contrôle | crée toutes les ressources des tenants, autorise, journalise | seul à piloter Docker pour le compte des tenants |

## Composants

| Composant | Service rendu | Port | Zone | Exposition | Durcissement |
|---|---|---|---|---|---|
| Caddy 2 | point d'entrée, TLS, répartition de charge | 80, 443 (admin 2019 en localhost) | front, storage, paas, chaque tenant | **seul conteneur publié** | lecture seule, seule capability NET_BIND_SERVICE |
| NGINX | front statique mutualisé (PaaS) | 8080 | paas | via Caddy | UID 101, lecture seule, aucune capability, liens refusés |
| Garage v2.5.0 | stockage S3 | 3900 (RPC 3901 interne) | storage | via Caddy | lecture seule, aucune capability, pas d'API d'administration |
| Back des tenants | application (CaaS) | 5001 | réseau du tenant | via Caddy | UID 10001 imposé, lecture seule, aucune capability, plafonds |
| PostgreSQL 17 | base managée (PaaS) | 5432 | réseau du tenant | aucune | UID 70 imposé, lecture seule, aucune capability, sans swap |
| sshd + passerelle | endpoint des tenants | 22 | hôte | VM | clé seule, commande imposée, aucun tunnel |

## Limites assumées
- Un seul hôte : point de défaillance unique pour toute la plateforme ; Caddy et Garage sont uniques.
- Un réseau Docker ne filtre pas par port (pas d'équivalent des groupes de sécurité), pas de flow logs.
- Le noyau est partagé entre tous les tenants : un conteneur isole moins qu'une VM ou une microVM.
- Les données ne sont pas chiffrées au repos, et l'opérateur peut tout lire (accès au moteur Docker).
- Les secrets sont à l'étape 2 sur 4 du cours : fichiers montés hors du dépôt, en clair sur le disque.
