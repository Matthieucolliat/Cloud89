# Endpoint SSH : le compte d'un tenant, authentifié par sa clé publique
USAGE+="  tenant-ssh <tenant>               installe la clé SSH publique reçue sur l'entrée standard (admin)
"

action_tenant_ssh() {
  require_admin
  local t="${1:-}"
  valid_tenant "$t" && tenant_exists "$t" || deny "tenant inconnu : $t"
  sudo -n /usr/local/sbin/cloud89-account "$t" || fail "création du compte SSH de $t impossible"
  accept "compte SSH de $t prêt : ssh $t@cloud89 <action>"
}
