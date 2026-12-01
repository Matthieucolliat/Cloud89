# Déroulé de la démonstration (15 minutes)

**Avant de passer** : `cloud89-status` tout en vert ; deux terminaux SSH ouverts sur la VM, dans `~/cloud89` ;
`docs/architecture.md` ouvert sur GitHub ; police du terminal agrandie.

| Temps | Séquence | Commandes | Ce que je dis |
|---|---|---|---|
| 0:00 | **Architecture** (2 min) | schéma de `docs/architecture.md` | un point d'entrée, quatre zones, aucun service partagé dans la zone d'un tenant ; front PaaS, back CaaS, base PaaS, S3 partagé ; demandes par SSH |
| 2:00 | **État** (1 min) | `cloud89-status` | tout ce que je vais montrer, vérifié en une commande ; c'est aussi mon premier réflexe en incident |
| 3:00 | **Refus d'accès entre tenants** (3 min) | `tests/s3-as tenant1 s3 ls s3://tenant2-docs` · `tests/s3-as tenant2 s3 cp s3://tenant1-docs/hello.txt -` · `c89 tenant1 db-create x@tenant2` · `docker save tenant2/web:1.0 \| c89 tenant1 back-deploy main docs 2` · `tail -n 4 /srv/cloud89/logs/control-plane.log` | authentifié mais pas autorisé ; l'identité vient de la clé SSH ; chaque refus est journalisé |
| 6:00 | **Test des flux** (2 min) | `tests/test-flux.sh` | chaque flux testé depuis sa vraie source, par nom et par adresse ; le test qui compte : depuis le voisin, et le pivot par Caddy |
| 8:00 | **Perte d'une instance** (3 min) | T1 : la sonde de 100 requêtes · T2 : `curl -s https://tenant1.cloud89.localhost/back/crash` · puis `grep -c`, `RestartCount` | 100 sur 100 ; Docker relance, Caddy réessaie sur l'instance vivante |
| 11:00 | **Restauration chronométrée** (3 min) | `c89 tenant1 db-backup main` · un message de plus · `docker rm -f cloud89-tenant1-db-main && docker volume rm cloud89-tenant1-db-main-data` · `curl …/back/db` (erreur) · `c89 tenant1 db-restore main` · `curl …/back/db` | le message écrit après la sauvegarde est perdu : c'est le RPO ; la durée affichée est le RTO ; l'appli n'a rien à reconfigurer |
| 14:00 | **Conclusion** (1 min) | `cloud89-status` | ce que je promets (L1), ce que je n'ai pas (un seul hôte, pas de chiffrement au repos, réseau sans filtrage par port) |

**La sonde** (terminal 1) :

    for i in $(seq 1 100); do printf '%s  %s\n' "$(date +%T.%3N)" "$(curl -s -w ' [%{http_code}]' https://tenant1.cloud89.localhost/back/instance | tr -d '\n')"; sleep 0.2; done | tee /tmp/sonde.log

**Si quelque chose casse pendant la démo** : `cloud89-status`, puis le runbook (`docs/runbook-incident.md`).
Le dire à voix haute : c'est aussi une démonstration.
