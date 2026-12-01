# Déclaration d'usage de l'IA

L'IA est autorisée sur tout le projet Cloud89. J'ai travaillé avec Claude (Anthropic) comme assistant,
étape par étape, en lui demandant d'expliquer chaque ligne avant de l'exécuter.

## Ce qui a été généré par l'IA
- **L'application de démonstration des tenants** (`exemple-tenant/back/server.js`, `exemple-tenant/ui/index.html`) :
  générée par l'IA, comme la fiche l'autorise.
- **Une première version des scripts et configurations** : plan de contrôle (`bin/`), configuration de Caddy,
  NGINX et Garage, `docker-compose.yml`, Dockerfiles, test des flux, configuration de sshd, sudo et systemd.
- **Un premier jet des documents** (L1, L2, architecture, matrice des flux, preuves, runbook), que j'ai relus
  et corrigés avec mes propres mesures.

## Ce que j'ai fait moi-même
- **Les choix d'architecture** : front mutualisé en PaaS, back en CaaS, base en PaaS, stockage partagé,
  endpoint SSH, d'après le schéma vu en cours ; NGINX pour le front (seule brique hors de la pile imposée, à faire valider par l'enseignant).
- **L'exécution, les tests et les mesures** sur ma VM : toutes les sorties des preuves sont les miennes
  (sondes, pgbench, durées de restauration et de redimensionnement).
- **Le diagnostic des erreurs rencontrées**, par exemple : le tueur OOM lors de l'installation avec la mémoire
  dynamique ; Garage qui ne lisait plus son secret après `cap_drop: ALL` (perte de CAP_DAC_OVERRIDE) ;
  le piège `trap EXIT` sur une variable locale détecté grâce à `set -u` ; Node qui ignorait en silence un
  certificat d'autorité illisible ; Caddy débranché des réseaux des tenants après une recréation par Compose.

## Ce que je sais expliquer
Toutes les lignes rendues, sauf celles de l'application de démonstration, comme le prévoit la fiche.
