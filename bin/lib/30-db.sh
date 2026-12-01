# Bases PostgreSQL managées (PaaS) : une instance par base, point d'accès stable
USAGE+="  db-create <nom>[@tenant]          crée une base PostgreSQL managée
  db-recreate <nom>[@tenant]        remplace le conteneur d'une base (données conservées)
"
PG_IMAGE="postgres:17-alpine"
DB_CPUS="0.5"
DB_MEMORY="512m"

db_conf() { echo "$STATE_DIR/tenants/$1/db-$2.conf"; }

# Lance le conteneur d'une base d'après sa configuration, puis attend qu'elle réponde
db_run() {
  local t="$1" n="$2" c="cloud89-$1-db-$2"
  . "$(db_conf "$t" "$n")"
  docker run -d --name "$c" \
    --network "cloud89-$t" --network-alias "$n.$t.db.cloud89.internal" \
    --label cloud89.tenant="$t" --label cloud89.service=db --label cloud89.resource="$n" \
    --user 70:70 --cap-drop ALL --security-opt no-new-privileges:true \
    --read-only --tmpfs /var/run/postgresql --tmpfs /tmp \
    --cpus "$CPUS" --memory "$MEMORY" --memory-swap "$MEMORY" --pids-limit 200 \
    --restart unless-stopped \
    -e POSTGRES_USER=cloud89 -e POSTGRES_DB="$n" \
    -e POSTGRES_PASSWORD_FILE=/run/secrets/admin_password \
    -v "$SECRETS_DIR/$t/db-$n-admin.password:/run/secrets/admin_password:ro" \
    -v "$c-data:/var/lib/postgresql/data" \
    "$PG_IMAGE" postgres -c log_connections=on -c log_disconnections=on >/dev/null
  for _ in $(seq 1 60); do
    docker exec "$c" pg_isready -q -h 127.0.0.1 -U cloud89 -d "$n" && return 0
    sleep 1
  done
  fail "la base $c ne répond pas après 60 s"
}

action_db_create() {
  target "${1:-}"
  local t="$R_TENANT" n="$R_NAME" c="cloud89-$R_TENANT-db-$R_NAME"
  local admin_pw="$SECRETS_DIR/$t/db-$n-admin.password" app_pw="$SECRETS_DIR/$t/db-$n.password"
  [[ -f "$(db_conf "$t" "$n")" ]] && deny "la base $n existe déjà pour $t"
  printf 'CPUS=%s\nMEMORY=%s\n' "$DB_CPUS" "$DB_MEMORY" > "$(db_conf "$t" "$n")"
  openssl rand -hex 24 > "$admin_pw"
  openssl rand -hex 24 > "$app_pw"
  chmod 644 "$admin_pw" "$app_pw"
  docker volume create --label cloud89.tenant="$t" "$c-data" >/dev/null
  db_run "$t" "$n"
  docker exec -i "$c" psql -q -v ON_ERROR_STOP=1 -U cloud89 -d "$n" >/dev/null <<SQL
CREATE ROLE app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD '$(cat "$app_pw")';
ALTER DATABASE "$n" OWNER TO app;
REVOKE ALL ON DATABASE "$n" FROM PUBLIC;
SQL
  accept "base $n créée : $n.$t.db.cloud89.internal:5432, utilisateur app ($DB_CPUS CPU, $DB_MEMORY)"
}

action_db_recreate() {
  target "${1:-}"
  [[ -f "$(db_conf "$R_TENANT" "$R_NAME")" ]] || deny "base inconnue : $R_NAME"
  docker rm -f "cloud89-$R_TENANT-db-$R_NAME" >/dev/null 2>&1 || true
  db_run "$R_TENANT" "$R_NAME"
  accept "base $R_NAME recréée : nouveau conteneur, même volume, même point d'accès"
}
