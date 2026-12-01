# Front des tenants (PaaS mutualisé) : le tenant envoie ses fichiers statiques, NGINX les sert
USAGE+="  front-deploy [@tenant]            publie l'archive tar reçue sur l'entrée standard
"
FRONT_MAX=$((50 * 1024 * 1024))

action_front_deploy() {
  target "ui${1:-}"
  local t="$R_TENANT" dir="$STATE_DIR/www/$R_TENANT"
  tmp="$(mktemp -d -p "$STATE_DIR/tenants/$t" front.XXXXXX)"
  trap 'rm -rf "$tmp"' EXIT
  head -c $((FRONT_MAX + 1)) > "$tmp/site.tar"
  (( $(stat -c %s "$tmp/site.tar") <= FRONT_MAX )) || deny "archive trop volumineuse (50 Mo au maximum)"
  tar -tvf "$tmp/site.tar" > "$tmp/types" 2>/dev/null || deny "archive tar illisible"
  tar -tf "$tmp/site.tar" > "$tmp/noms"
  [[ -z "$(cut -c1 "$tmp/types" | tr -d 'd-')" ]] || deny "archive refusée : seuls les fichiers et dossiers sont acceptés"
  grep -qE '(^/|(^|/)\.\.(/|$))' "$tmp/noms" && deny "archive refusée : chemin absolu ou remontée (..)"
  mkdir "$tmp/site"
  tar -xf "$tmp/site.tar" -C "$tmp/site" --no-same-owner --no-same-permissions
  [[ -f "$tmp/site/index.html" ]] || deny "archive refusée : index.html manquant"
  chmod -R u=rwX,go=rX "$tmp/site"
  rm -rf "$dir.old"
  mv "$dir" "$dir.old" && mv "$tmp/site" "$dir" && rm -rf "$dir.old"
  accept "front de $t publié : $(find "$dir" -type f | wc -l) fichiers, https://$t.cloud89.localhost/ui/"
}
