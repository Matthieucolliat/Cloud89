# Déclaration d'usage de l'IA

L'IA est autorisée sur tout le projet. J'ai travaillé avec Claude (Anthropic), étape par étape : à chaque étape, l'IA
proposait une solution et expliquait chaque ligne ; je la validais ou la faisais modifier, je l'exécutais sur ma VM,
je vérifiais le résultat et je remontais les erreurs.

## Répartition du travail

| Domaine | Conception | Mise en œuvre et vérification |
|---|---|---|
| Architecture (front PaaS, back CaaS, base PaaS, S3 partagé, plan de contrôle et endpoint) | moi, d'après le schéma vu en cours | moi |
| Choix des briques (NGINX en front, Caddy en répartiteur unique, base en PaaS, HTTPS pour le S3, sauvegarde et journalisation des bases) | moi | moi |
| Hôte (Hyper-V, VM Ubuntu Server, dimensionnement) | moi (l'IA m'a aidé pour l'allocation des ressources) | moi : création, installation, diagnostic du crash OOM de la première installation |
| Nomenclature | proposée par l'IA, validée par moi | moi |
| Sécurité réseau (plan d'adressage, réseaux internes, blocage du pivot par Caddy) | avec l'IA | moi : mise en place, test des flux (22 conformes sur 22) |
| Endpoint SSH | moi pour le besoin (endpoint vu en cours) ; l'IA a proposé SSH et `ForceCommand` | moi : déploiement, tests de refus (shell, tunnel, clé d'un autre tenant), repérage du problème du `--as` |
| Durcissement des conteneurs | proposé par l'IA | moi : mise en place, diagnostic de Garage après `cap_drop: ALL` |
| Plan de contrôle (code de `bin/`) | écrit par l'IA | moi : exécution, tests, signalement des bugs (liste blanche, `trap EXIT`, certificat de Node) |
| Sauvegarde et restauration | avec l'IA (`pg_dump`, bucket séparé, minuteur de 15 min) | moi : mise en place, restauration chronométrée (2,6 s) |
| Redimensionnement et mesures | avec l'IA | moi : mesures pgbench (856 → 3 843 TPS), interruptions mesurées |
| Tests et outils (`test-flux.sh`, `cloud89-status`, sonde) | écrits par l'IA | moi : exécution et mesures |
| Images (Dockerfile multi-étapes, version naïve, digests) | écrits par l'IA | moi : construction, comparaison (265 Mo contre 1,66 Go), contrôle des secrets |
| Application de démonstration | générée par l'IA, comme la fiche l'autorise | moi : déploiement |
| Documents et diaporama | premiers jets de l'IA | moi : relecture, mesures, corrections |

## Ce que je sais expliquer

Toutes les lignes rendues, sauf celles de l'application de démonstration, comme le prévoit la fiche.
