# Déclaration d'usage de l'IA

L'IA est autorisée sur tout le projet. J'ai travaillé avec Claude (Anthropic), étape par étape : il proposait,
expliquait chaque ligne, et j'exécutais sur ma VM. Voici, point par point, ce qui vient de l'IA et ce qui vient de moi.

## Ce que l'IA a fait

| Domaine | Ce que l'IA a proposé ou écrit |
|---|---|
| **Hôte** | le choix d'Hyper-V plutôt que VirtualBox, Ubuntu Server 26.04 LTS, le dimensionnement (8 Go fixes, 4 vCPU), les commandes PowerShell de création de la VM |
| **Plan d'adressage** | les plages 10.89.0.0/24 à 10.89.2.0/24 pour le socle, et 10.89.128.0/17 pour les tenants, qui permet de les bloquer d'une seule règle |
| **Nomenclature** | la règle `ressource.tenant.service.cloud89.zone`, les noms de tenants sans tiret et la liste de noms réservés (validées par moi) |
| **Sécurité réseau** | le blocage du pivot par Caddy (403 pour la plage des tenants), les réseaux `internal`, l'alias `s3.cloud89.internal` |
| **Durcissement** | les options de tous les conteneurs (lecture seule, `cap_drop`, `no-new-privileges`, utilisateurs imposés, plafonds), la configuration NGINX contre la traversée de répertoires |
| **Plan de contrôle** | la conception et le code de `bin/cloud89` et de `bin/lib/` : identité, autorisation `nom@tenant`, journal, verrou, création des tenants, des clés S3, des bases (rôle `app` sur le modèle RDS), déploiement du front et du back avec leurs contrôles |
| **Endpoint SSH** | le choix de SSH pour la CLI des clients (bonus B4), la passerelle, la configuration de sshd et de sudo, `cloud89-account`, la CLI `c89` |
| **Sauvegarde** | `pg_dump` vers un bucket séparé, le minuteur systemd toutes les 15 min, la procédure de restauration, le redimensionnement avec `shared_buffers` |
| **Images** | le Dockerfile multi-étapes, la version naïve de comparaison, l'épinglage par digest |
| **Tests et outils** | `tests/test-flux.sh`, `tests/s3-as`, la sonde de disponibilité, `bin/cloud89-status` |
| **Application** | l'application de démonstration des tenants (`server.js`, `index.html`), comme la fiche l'autorise |
| **Documents** | les premiers jets de L1, L2, de la trame L3, de l'architecture, de la matrice des flux, des preuves, du runbook, de la démo et du diaporama |
| **Débogage** | l'explication des erreurs rencontrées et les corrections (OOM, `dpkg`, capabilities de Garage, `trap EXIT`, certificat de Node, `reconcile`) |

## Ce que j'ai fait moi-même

- **L'architecture fonctionnelle**, d'après le schéma vu en cours : un front mutualisé en PaaS, un back par client en
  CaaS sur le port 5001, une base PostgreSQL par client, un S3 partagé, un plan de contrôle avec un endpoint.
- **Les choix techniques** : NGINX pour le front (à faire valider par l'enseignant) et Caddy comme répartiteur unique,
  un dossier par client distingué par l'URL, la base en PaaS plutôt qu'en CaaS, le HTTPS sur le port 443 pour le S3,
  la journalisation et la sauvegarde des bases.
- **La décision de tout reconstruire** après la séance du 10/11, sur cette nouvelle architecture.
- **L'exécution de toutes les étapes** sur ma VM, et toutes les mesures des preuves : sondes, test des flux, durées de
  restauration et de redimensionnement, pgbench, tailles d'images.
- **Le repérage des erreurs** et le retour des sorties à l'IA à chaque étape, puis la vérification des corrections.
- **La relecture des documents**, que je dois pouvoir défendre.

## Ce que je sais expliquer

Toutes les lignes rendues, sauf celles de l'application de démonstration, comme le prévoit la fiche.
