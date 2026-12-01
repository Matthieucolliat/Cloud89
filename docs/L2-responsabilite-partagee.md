# L2 — Matrice de responsabilité partagée : la base de données managée

**Service choisi : la base PostgreSQL managée**, parce que c'est celui où la frontière est la plus riche.
Le tenant ne voit ni le conteneur ni l'hôte : il reçoit un point d'accès et un mot de passe. C'est donc à
Cloud89 d'assumer tout ce qu'il ne voit pas, et la comparaison avec AWS RDS montre ce qu'un service managé
de production fait de plus.

| Couche | Ce que Cloud89 assure | Ce que le tenant assure | Qui répond si ça casse |
|---|---|---|---|
| **Hôte** (VM, noyau, Docker) | correctifs, capacité, isolation entre tenants (non-root, aucune capability, lecture seule, plafonds) | rien, il ne le voit pas | **Cloud89** |
| **Réseau** | réseau interne dédié, aucun port publié, nom stable `main.<tenant>.db.cloud89.internal` | n'utiliser que ce point d'accès | **Cloud89** pour l'isolation ; le tenant pour ce que son back expose |
| **Logiciel du service** (PostgreSQL) | installation, configuration (cache adapté au quota), journal des connexions | rien | **Cloud89** |
| **Mises à jour** | images épinglées par digest, mises à jour en fenêtre de maintenance | supporter la version majeure fournie | **Cloud89** |
| **Sauvegardes** | dump logique toutes les 15 min, copie dans un bucket dont il a seul la clé, restauration | **tester sa restauration** (`db-restore`) et demander une sauvegarde avant une opération risquée | **Cloud89** pour leur existence ; le tenant pour la vérification |
| **Données** | ne pas les lire, ne pas les perdre au-delà du RPO | leur contenu, leur schéma, leur classification | **le tenant** |
| **Accès** | générer le mot de passe et le remettre une fois ; rôle `app` sans super-utilisateur | protéger le mot de passe, gérer les droits dans sa base | **le tenant** (un mot de passe fuité est de son fait) |

Le critère d'imputation est celui du cours : qui maîtrisait la configuration qui a rendu l'incident possible.

## Comparaison avec AWS RDS for PostgreSQL

| | Cloud89 | AWS RDS |
|---|---|---|
| Point d'accès stable | oui, alias DNS sur le réseau du tenant | oui, endpoint DNS |
| Compte du client | `app`, propriétaire de sa base, pas super-utilisateur | utilisateur maître, membre de `rds_superuser`, pas super-utilisateur |
| Sauvegardes | dump logique toutes les 15 min, rétention de 20 copies locales | sauvegardes automatiques et journaux de transactions : restauration à la seconde près (RPO ≈ 5 min) |
| Haute disponibilité | aucune : une seule instance, un seul hôte | Multi-AZ : réplique synchrone et bascule automatique |
| Redimensionnement | recréation du conteneur, interruption de 2,4 s | changement de classe d'instance, interruption de quelques minutes (ou bascule Multi-AZ) |
| Chiffrement | en transit jusqu'à Caddy ; rien au repos | au repos avec KMS, en transit avec TLS jusqu'à la base |
| Supervision | journal des connexions, `cloud89-status` | CloudWatch, Performance Insights, journaux exportables |
| Réplicas de lecture | non | oui |

**Ce qui fait que la base est « managée », et pas un simple conteneur PostgreSQL** : le tenant ne touche à
rien d'autre que ses données. Le mot de passe est généré, le point d'accès ne change pas quand le conteneur
change, la sauvegarde et la restauration sont fournies et chronométrées, la capacité se change sur demande,
et chaque action est journalisée. Ce qui manque pour égaler RDS : la redondance, la restauration à un instant
précis et le chiffrement au repos.
