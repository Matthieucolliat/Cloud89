# Sauvegarde et restauration des bases : dump logique, copie locale et copie dans un bucket séparé
USAGE+="  db-backup <nom>[@tenant]          sauvegarde une base (copie locale et bucket cloud89-backups)
  db-backup-all                     sauvegarde toutes les bases (admin, lancé toutes les 15 min)
  db-restore <nom>[@tenant] [clé]   restaure une base depuis sa dernière sauvegarde (ou la clé donnée)
"
BACKUP_KEEP=20

# L'AWS CLI avec l'identité de sauvegarde de la plateforme (aucun tenant ne la possède)
s3_platform() {
  ( set -a; . "$SECRETS_DIR/platform/s3-backup.env"; set +a
    AWS_CONFIG_FILE="$ROOT_DIR/tests/aws-config" aws "$@" )
}

# Sauvegarde une base ; affiche la clé de l'objet créé dans le bucket
db_backup_one() {
  local t="$1" n="$2" c="cloud89-$1-db-$2" stamp f
  stamp="$(date +%Y%m%dT%H%M%S)"
  mkdir -p "$STATE_DIR/backups/$t"
  f="$STATE_DIR/backups/$t/$n-$stamp.dump"
  docker exec "$c" pg_dump -U cloud89 -d "$n" -Fc > "$f" || { rm -f "$f"; return 1; }
  s3_platform s3 cp --quiet "$f" "s3://cloud89-backups/$t/$n/$stamp.dump" || return 1
  ls -1t "$STATE_DIR/backups/$t/$n-"*.dump | tail -n +$((BACKUP_KEEP + 1)) | xargs -r rm -f
  echo "$t/$n/$stamp.dump"
}

action_db_backup() {
  target "${1:-}"
  local key
  [[ -f "$(db_conf "$R_TENANT" "$R_NAME")" ]] || deny "base inconnue : $R_NAME"
  key="$(db_backup_one "$R_TENANT" "$R_NAME")" || fail "sauvegarde de $R_NAME impossible"
  accept "base $R_NAME sauvegardée : s3://cloud89-backups/$key, et copie locale"
}

action_db_backup_all() {
  require_admin
  local f t n count=0
  for f in "$STATE_DIR"/tenants/*/db-*.conf; do
    [[ -f "$f" ]] || continue
    t="$(basename "$(dirname "$f")")"; n="$(basename "$f" .conf)"; n="${n#db-}"
    db_backup_one "$t" "$n" >/dev/null || fail "sauvegarde de $n ($t) impossible"
    count=$((count + 1))
  done
  accept "$count bases sauvegardées"
}

action_db_restore() {
  target "${1:-}"
  local t="$R_TENANT" n="$R_NAME" c="cloud89-$R_TENANT-db-$R_NAME" key debut
  [[ -f "$(db_conf "$t" "$n")" ]] || deny "base inconnue : $n"
  key="${2:-$(s3_platform s3 ls "s3://cloud89-backups/$t/$n/" | awk '{print $4}' | sort | tail -n 1)}"
  [[ "$key" =~ ^[0-9]{8}T[0-9]{6}\.dump$ ]] || deny "aucune sauvegarde valide pour $n"
  RESTORE_TMP="$(mktemp -p "$STATE_DIR/tenants/$t" restore.XXXXXX)"
  trap 'rm -f "$RESTORE_TMP"' EXIT
  s3_platform s3 cp --quiet "s3://cloud89-backups/$t/$n/$key" "$RESTORE_TMP" \
    || fail "téléchargement de la sauvegarde impossible"
  debut="$(date +%s.%N)"
  docker rm -f "$c" >/dev/null 2>&1 || true
  docker volume rm "$c-data" >/dev/null 2>&1 || true
  docker volume create --label cloud89.tenant="$t" "$c-data" >/dev/null
  db_run "$t" "$n"
  db_create_role "$t" "$n"
  docker exec -i "$c" pg_restore -U cloud89 -d "$n" --single-transaction < "$RESTORE_TMP" \
    || fail "restauration de $n échouée"
  accept "base $n restaurée depuis $key en $(elapsed "$debut") s, même point d'accès"
}
