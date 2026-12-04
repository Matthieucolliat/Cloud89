# Déclaration d'usage de l'IA
 
L'IA est autorisée sur tout le projet. J'ai travaillé avec Claude (Anthropic), étape par étape : à chaque étape, l'IA
proposait une solution et expliquait chaque ligne ; je la validais ou la faisais modifier, je l'exécutais sur ma VM,
je vérifiais le résultat et je remontais les erreurs.
 
## Répartition du travail
 
| Domaine | Conception | Mise en œuvre, correction et vérification |
|---|---|---|
| Architecture (front PaaS, back CaaS, base PaaS, S3 partagé, plan de contrôle et endpoint) | moi | moi |
| Choix des briques (NGINX en front, Caddy en répartiteur unique, base en PaaS, HTTPS pour le S3, sauvegarde et journalisation des bases) | moi | moi |
| Hôte (Hyper-V, VM Ubuntu Server, dimensionnement) | avec l'IA | moi : création, installation ; crash de la première installation signalé, diagnostiqué avec l'IA |
| Nomenclature | proposée par l'IA, validée par moi | moi |
| Sécurité réseau (plan d'adressage, réseaux internes, blocage du pivot par Caddy) | avec l'IA | moi : mise en place, test des flux |
| Endpoint SSH | moi pour le besoin ; l'IA a proposé SSH et `ForceCommand` | moi : déploiement, tests de refus |
| Durcissement des conteneurs | proposé par l'IA | moi : mise en place, pannes signalées et corrigées 
| Plan de contrôle (code de `bin/`) | écrit par l'IA | moi : exécution, tests, signalement des bugs |
| Sauvegarde et restauration | moi pour le besoin ; mise en œuvre proposée par l'IA | moi : mise en place, restauration chronométrée |
| Redimensionnement et mesures | avec l'IA | moi : mesures pgbench, interruptions mesurées |
| Tests et outils (`test-flux.sh`, `cloud89-status`, sonde) | écrits par l'IA | moi : exécution et mesures |
| Images (Dockerfile multi-étapes, version naïve, digests) | l'IA | moi : construction, comparaison, contrôle des secrets |
| Application de démonstration | générée par l'IA | moi : déploiement |
| Entraînement à l'incident | scénarios proposés par l'IA | moi : pannes provoquées et réparées, bug de `front-deploy` découvert |
| Documents et diaporama | IA | moi : relecture, mesures, corrections |
