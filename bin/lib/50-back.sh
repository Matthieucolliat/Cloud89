# Back des tenants (CaaS) : le tenant fournit son image, Cloud89 l'exécute sous ses propres règles
USAGE+="  back-deploy <base>[@tenant] <bucket> [n]  déploie l'image reçue sur l'entrée standard (n de 2 à 4)
"
BACK_CPUS="0.25"
BACK_MEMORY="256m"
BACK_MAX_IMAGE=$((600 * 1024 * 1024))

# Noms d'image déclarés dans une archive produite par "docker save"
image_names() {
  { tar -xOf "$1" manifest.json 2>/dev/null | jq -r '.[].RepoTags[]?'
    tar -xOf "$1" index.json 2>/dev/null | jq -r '.manifests[].annotations["io.containerd.image.name"] // empty'
  } | sed -E 's#^docker\.io/##' | sort -u
}

# Lance l'instance n°i du back d'un tenant, avec les règles imposées par Cloud89
back_run_instance() {
  local t="$1" i="$2" c="cloud89-$1-back-$2"
  . "$STATE_DIR/tenants/$t/back.conf"
  docker run -d --name "$c" --init \
    --network "cloud89-$t" --network-alias "back.$t.app.cloud89.internal" \
    --label cloud89.tenant="$t" --label cloud89.service=back \
    --user 10001:10001 --cap-drop ALL --security-opt no-new-privileges:true \
    --read-only --tmpfs /tmp:size=16m \
    --cpus "$CPUS" --memory "$MEMORY" --memory-swap "$MEMORY" --pids-limit 100 \
    --restart unless-stopped \
    -e PORT=5001 -e TENANT="$t" -e INSTANCE_NAME="$c" \
    -e PGHOST="$DB.$t.db.cloud89.internal" -e PGUSER=app -e PGDATABASE="$DB" \
    -e PGPASSWORD_FILE=/run/secrets/db_password \
    -e S3_ENDPOINT=https://s3.cloud89.internal -e S3_BUCKET="$BUCKET" \
    -e S3_CREDENTIALS_FILE=/run/secrets/s3.env \
    -e NODE_EXTRA_CA_CERTS=/run/secrets/cloud89-ca.crt \
    -v "$SECRETS_DIR/$t/db-$DB.password:/run/secrets/db_password:ro" \
    -v "$SECRETS_DIR/$t/s3.env:/run/secrets/s3.env:ro" \
    -v "$STATE_DIR/pki/cloud89-root.crt:/run/secrets/cloud89-ca.crt:ro" \
    "$IMAGE" >/dev/null
}

# Attend que l'instance réponde sur /health, en l'interrogeant depuis Caddy
wait_back() {
  local c="$1" t="$2" ip
  for _ in $(seq 1 30); do
    ip="$(docker inspect -f "{{(index .NetworkSettings.Networks \"cloud89-$t\").IPAddress}}" "$c" 2>/dev/null || true)"
    [[ -n "$ip" ]] && docker exec "$CADDY" wget -qO- -T 2 "http://$ip:5001/health" >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}

action_back_deploy() {
  target "${1:-}"
  local t="$R_TENANT" db="$R_NAME" bucket="${2:-}" n="${3:-2}" names name i c
  [[ -f "$(db_conf "$t" "$db")" ]] || deny "base inconnue pour $t : $db"
  valid_name "$bucket" && garage bucket info "$t-$bucket" >/dev/null || deny "bucket inconnu pour $t : $bucket"
  [[ "$n" =~ ^[2-4]$ ]] || deny "nombre d'instances invalide (2 à 4)"
  tmp="$(mktemp -p "$STATE_DIR/tenants/$t" image.XXXXXX)"
  trap 'rm -f "$tmp"' EXIT
  head -c $((BACK_MAX_IMAGE + 1)) > "$tmp"
  (( $(stat -c %s "$tmp") <= BACK_MAX_IMAGE )) || deny "image trop volumineuse (600 Mo au maximum)"
  names="$(image_names "$tmp")"
  [[ -n "$names" ]] || deny "archive d'image illisible"
  while read -r name; do
    [[ "$name" =~ ^$t/[a-z0-9._-]+:[A-Za-z0-9._-]+$ ]] || deny "nom d'image refusé : $name (doit commencer par $t/)"
  done <<<"$names"
  docker load -i "$tmp" >/dev/null
  name="$(head -n1 <<<"$names")"
  printf 'IMAGE=%s\nDB=%s\nBUCKET=%s\nINSTANCES=%s\nCPUS=%s\nMEMORY=%s\n' \
    "$name" "$db" "$t-$bucket" "$n" "$BACK_CPUS" "$BACK_MEMORY" > "$STATE_DIR/tenants/$t/back.conf"
  for i in $(seq 1 "$n"); do
    c="cloud89-$t-back-$i"
    docker rm -f "$c" >/dev/null 2>&1 || true
    back_run_instance "$t" "$i"
    wait_back "$c" "$t" || fail "l'instance $c ne répond pas sur /health"
  done
  for c in $(docker ps -a --filter label=cloud89.tenant="$t" --filter label=cloud89.service=back --format '{{.Names}}'); do
    (( ${c##*-} <= n )) || docker rm -f "$c" >/dev/null
  done
  accept "back de $t déployé ($name) : $n instances, https://$t.cloud89.localhost/back/"
}
