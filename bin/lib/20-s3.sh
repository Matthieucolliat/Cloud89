# Stockage S3 : une identité Garage par tenant, des buckets préfixés par son nom
USAGE+="  s3-create <nom>[@tenant]          crée le bucket <tenant>-<nom>
  platform-init                     crée le bucket de sauvegarde de la plateforme (admin)
"

# Crée une clé Garage et range ses identifiants dans un fichier, sans jamais les afficher
garage_key_to_file() {   # $1 nom de la clé, $2 fichier, $3 droits du fichier
  local out id secret
  out="$(garage key create "$1")"
  id="$(awk '/^Key ID:/ {print $3}' <<<"$out")"
  secret="$(awk '/^Secret key:/ {print $3}' <<<"$out")"
  [[ -n "$id" && -n "$secret" ]] || fail "lecture de la clé Garage impossible"
  ( umask 077
    printf 'AWS_ACCESS_KEY_ID=%s\nAWS_SECRET_ACCESS_KEY=%s\n' "$id" "$secret" > "$2" )
  chmod "$3" "$2"
}
key_id() { awk -F= '/^AWS_ACCESS_KEY_ID=/ {print $2}' "$1"; }

action_s3_create() {
  target "${1:-}"
  local b="$R_TENANT-$R_NAME" f="$SECRETS_DIR/$R_TENANT/s3.env"
  garage bucket info "$b" >/dev/null && deny "le bucket $b existe déjà"
  [[ -f "$f" ]] || garage_key_to_file "$R_TENANT" "$f" 644
  garage bucket create "$b" >/dev/null
  garage bucket allow --read --write "$b" --key "$(key_id "$f")" >/dev/null
  accept "bucket $b créé, lecture et écriture pour la seule clé de $R_TENANT"
}

action_platform_init() {
  require_admin
  local f="$SECRETS_DIR/platform/s3-backup.env"
  [[ -f "$f" ]] && deny "plateforme déjà initialisée"
  mkdir -p "$SECRETS_DIR/platform"
  chmod 700 "$SECRETS_DIR/platform"
  garage_key_to_file cloud89-backup "$f" 600
  garage bucket create cloud89-backups >/dev/null
  garage bucket allow --read --write cloud89-backups --key "$(key_id "$f")" >/dev/null
  accept "bucket cloud89-backups créé, réservé à la clé de sauvegarde de la plateforme"
}
