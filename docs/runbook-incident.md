# Runbook d'incident

Premier réflexe, toujours : **`cloud89-status`**. Il dit ce qui est cassé. Ensuite, la ligne du tableau.
Après chaque réparation : `cloud89-status` puis `tests/test-flux.sh`.

| Ce que montre `cloud89-status` | Cause probable | Diagnostic | Réparation |
|---|---|---|---|
| KO « Caddy branché sur les réseaux des tenants », tous les sites en 502/000 | Caddy recréé (Compose) ou débranché | `docker inspect cloud89-caddy` (réseaux) | `cloud89 --as admin reconcile` |
| KO `cloud89-caddy` / `cloud89-garage` / `cloud89-paas-front` | conteneur du socle arrêté ou supprimé | `docker ps -a`, `docker compose logs <service>` | `docker compose up -d`, puis `cloud89 --as admin reconcile` |
| KO sur une base, `/back/visits` en 500 | conteneur de base arrêté ou supprimé | `docker ps -a --filter label=cloud89.service=db` | `cloud89 --as admin db-recreate <base>@<tenant>` |
| La base redémarre mais les données ont disparu | volume supprimé | `docker volume ls --filter label=cloud89.tenant` | `cloud89 --as admin db-restore <base>@<tenant>` |
| KO sur les instances d'un back, `/back/` en 502 | instances arrêtées ou supprimées | `docker ps -a --filter label=cloud89.service=back` | `docker save <tenant>/web:1.0 \| c89 <tenant> back-deploy main docs 2` |
| `/ui/` en 404 ou page d'attente | fichiers du front supprimés | `ls /srv/cloud89/www/<tenant>` | `tar -C exemple-tenant/ui -cf - . \| c89 <tenant> front-deploy` |
| Un site entier répond 404 ou n'a plus de certificat | route du tenant supprimée | `ls /srv/cloud89/routes` | `cloud89 --as admin reconcile` (réécrit les routes) |
| Plusieurs conteneurs d'un tenant KO en même temps | réseau du tenant supprimé | `docker network ls --filter label=cloud89.tenant` | recréer le tenant, puis `db-recreate`, `back-deploy`, `reconcile` |
| KO « dernière sauvegarde automatique » | sauvegarde en échec | `journalctl -u cloud89-backup -n 20` | corriger, puis `cloud89 --as admin db-backup-all` |
| S3 en erreur pour tous | Garage arrêté, ou layout perdu | `docker exec cloud89-garage /garage status` | `docker compose up -d garage` ; si « NO ROLE ASSIGNED » : refaire le layout |

Pour le compte rendu : `grep '<heure>' /srv/cloud89/logs/control-plane.log`, `docker events --since 30m`
(ce qui a été créé, arrêté ou supprimé, et quand), `journalctl --since "30 min ago"`.
