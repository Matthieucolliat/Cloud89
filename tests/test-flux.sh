#!/usr/bin/env bash
# test-flux.sh — vérifie la matrice des flux de Cloud89 (EX-07) : les flux autorisés, et les interdits
set -uo pipefail
OK=0; KO=0
B1=cloud89-tenant1-back-1; B2=cloud89-tenant2-back-1
D1=cloud89-tenant1-db-main; D2=cloud89-tenant2-db-main
CADDY=cloud89-caddy; NGINX=cloud89-paas-front

ip_of()     { docker inspect -f "{{(index .NetworkSettings.Networks \"$2\").IPAddress}}" "$1"; }
node_tcp()  { docker exec "$1" node -e "const s=require('net').connect({host:'$2',port:$3,timeout:2000},()=>process.exit(0));s.on('error',()=>process.exit(1));s.on('timeout',()=>process.exit(1));" >/dev/null 2>&1; }
nc_tcp()    { docker exec "$1" nc -z -w 2 "$2" "$3" >/dev/null 2>&1; }
host_tcp()  { timeout 2 bash -c "</dev/tcp/$1/$2" 2>/dev/null; }
node_https(){ docker exec "$1" node -e "require('https').get({host:'$2',servername:'$2',path:'$4',headers:{Host:'$3'},timeout:3000},r=>{let b='';r.on('data',d=>b+=d);r.on('end',()=>console.log(r.statusCode+' '+b))}).on('error',e=>console.log('ERR '+e.code))" 2>/dev/null; }
contains()  { local motif="$1"; shift; "$@" | grep -q "$motif"; }

# check <attendu : passe|bloqué> <description> <commande de test...>
check() {
  local attendu="$1" desc="$2" obtenu etat; shift 2
  if "$@"; then obtenu="passe"; else obtenu="bloqué"; fi
  if [[ "$obtenu" == "$attendu" ]]; then etat="OK"; OK=$((OK + 1)); else etat="KO"; KO=$((KO + 1)); fi
  printf '  %-2s  %-66s attendu: %-7s obtenu: %s\n' "$etat" "$desc" "$attendu" "$obtenu"
}

D1_IP="$(ip_of $D1 cloud89-tenant1)"; D2_IP="$(ip_of $D2 cloud89-tenant2)"
B2_IP="$(ip_of $B2 cloud89-tenant2)"; B1_IP="$(ip_of $B1 cloud89-tenant1)"
G_IP="$(ip_of cloud89-garage cloud89_storage)"; N_IP="$(ip_of $NGINX cloud89_paas)"

echo "== Flux autorisés =="
check passe  "F1  client -> Caddy :443 (HTTPS)"                         contains "opérationnelle" curl -s https://cloud89.localhost
check passe  "F1  client -> Caddy :80 redirigé vers 443"                contains "308" curl -sI http://cloud89.localhost
check passe  "F2  Caddy -> NGINX :8080"                                 nc_tcp $CADDY paas-front 8080
check passe  "F3  Caddy -> back de tenant1 :5001"                       nc_tcp $CADDY back.tenant1.app.cloud89.internal 5001
check passe  "F4  Caddy -> Garage :3900"                                nc_tcp $CADDY garage 3900
check passe  "F5  back tenant1 -> sa base :5432"                        node_tcp $B1 main.tenant1.db.cloud89.internal 5432
check passe  "F5  back tenant2 -> sa base :5432"                        node_tcp $B2 main.tenant2.db.cloud89.internal 5432
check passe  "F6  back tenant1 -> S3 via Caddy :443 (Garage répond)"    contains "AccessDenied" node_https $B1 s3.cloud89.internal s3.cloud89.internal /
check passe  "F6  back tenant2 -> S3 via Caddy :443 (Garage répond)"    contains "AccessDenied" node_https $B2 s3.cloud89.internal s3.cloud89.internal /

echo "== Flux interdits =="
check bloqué "I1  back tenant1 -> base tenant2, par son nom"            node_tcp $B1 main.tenant2.db.cloud89.internal 5432
check bloqué "I1  back tenant1 -> base tenant2, par son adresse $D2_IP" node_tcp $B1 "$D2_IP" 5432
check bloqué "I2  back tenant2 -> base tenant1 (depuis le voisin)"      node_tcp $B2 "$D1_IP" 5432
check bloqué "I3  back tenant1 -> back tenant2 :5001"                   node_tcp $B1 "$B2_IP" 5001
check bloqué "I4  back tenant2 -> back tenant1 via Caddy (Host forgé)"  contains "Back de tenant1" node_https $B2 s3.cloud89.internal tenant1.cloud89.localhost /back/
check bloqué "I5  back tenant1 -> Garage en direct :3900"               node_tcp $B1 "$G_IP" 3900
check bloqué "I6  back tenant1 -> NGINX en direct :8080"                node_tcp $B1 "$N_IP" 8080
check bloqué "I7  NGINX -> back tenant1 :5001"                          nc_tcp $NGINX "$B1_IP" 5001
check bloqué "I8  back tenant1 -> Internet (1.1.1.1:443)"               node_tcp $B1 1.1.1.1 443
check bloqué "I8  base tenant1 -> Internet (1.1.1.1:443)"               nc_tcp $D1 1.1.1.1 443
check bloqué "I8  NGINX -> Internet (1.1.1.1:443)"                      nc_tcp $NGINX 1.1.1.1 443
check bloqué "I9  hôte -> base :5432 (aucun port publié)"               host_tcp 127.0.0.1 5432
check bloqué "I9  hôte -> back :5001 (aucun port publié)"               host_tcp 127.0.0.1 5001

echo "== Bilan : $OK conformes, $KO non conformes =="
(( KO == 0 ))
