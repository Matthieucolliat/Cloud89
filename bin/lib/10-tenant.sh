# Tenants : réseau isolé, branchement de Caddy, dossiers, route publique
USAGE+="  tenant-create <tenant>            crée un tenant (admin)
  tenant-list                       liste les tenants et leur plage d'adresses (admin)
  reconcile                         rebranche Caddy sur les réseaux des tenants (admin)
"

# Première plage libre dans 10.89.128.0/17, la plage réservée aux tenants
next_subnet() {
  local used i
  used="$(docker network ls -q --filter label=cloud89.tenant \
          | xargs -r docker network inspect -f '{{(index .IPAM.Config 0).Subnet}}')"
  for i in $(seq 128 255); do
    grep -qx "10.89.$i.0/24" <<<"$used" || { echo "10.89.$i.0/24"; return 0; }
  done
  return 1
}

# Caddy rejoint le réseau du tenant, sous le nom s3.cloud89.internal
connect_caddy() {
  docker network connect --alias s3.cloud89.internal "cloud89-$1" "$CADDY" 2>/dev/null || true
}

# Route publique du tenant : /ui vers le front mutualisé, /back vers ses instances
write_tenant_route() {
  local t="$1"
  cat > "$STATE_DIR/routes/$t.caddy" <<ROUTE
$t.cloud89.localhost {
	import commun
	route {
		respond @depuis_tenants "Refusé : un tenant ne joint pas cette adresse" 403
		redir /ui /ui/ 308
		handle_path /ui/* {
			reverse_proxy paas-front:8080
		}
		handle_path /back/* {
			reverse_proxy {
				dynamic a {
					name back.$t.app.cloud89.internal
					port 5001
					refresh 1s
				}
				lb_policy round_robin
				lb_try_duration 5s
				lb_try_interval 250ms
				fail_duration 10s
				unhealthy_status 503
			}
		}
		redir * /ui/ 302
	}
}
ROUTE
}

action_tenant_create() {
  require_admin
  local t="${1:-}" subnet
  valid_tenant "$t" || deny "nom de tenant invalide (minuscules et chiffres, 20 au maximum)"
  [[ " $RESERVED " != *" $t "* ]] || deny "nom réservé : $t"
  tenant_exists "$t" && deny "le tenant $t existe déjà"
  subnet="$(next_subnet)" || fail "plus aucune plage d'adresses libre"
  docker network create --internal --subnet "$subnet" \
    --label cloud89.tenant="$t" "cloud89-$t" >/dev/null
  connect_caddy "$t"
  mkdir -p "$SECRETS_DIR/$t" "$STATE_DIR/tenants/$t" "$STATE_DIR/www/$t"
  chmod 700 "$SECRETS_DIR/$t"
  echo "<h1>Cloud89 : le front de $t n'est pas encore déployé</h1>" > "$STATE_DIR/www/$t/index.html"
  write_tenant_route "$t"
  caddy_reload
  accept "tenant $t créé : réseau cloud89-$t ($subnet), https://$t.cloud89.localhost/ui/ et /back/"
}

action_tenant_list() {
  require_admin
  local net
  for net in $(docker network ls --filter label=cloud89.tenant --format '{{.Name}}'); do
    printf '%-20s %s\n' "${net#cloud89-}" \
      "$(docker network inspect -f '{{(index .IPAM.Config 0).Subnet}}' "$net")"
  done
  accept "liste des tenants"
}

action_reconcile() {
  require_admin
  local net
  for net in $(docker network ls --filter label=cloud89.tenant --format '{{.Name}}'); do
    connect_caddy "${net#cloud89-}"; write_tenant_route "${net#cloud89-}"
  done
  caddy_reload
  accept "Caddy rebranché sur tous les réseaux de tenants, routes rechargées"
}
