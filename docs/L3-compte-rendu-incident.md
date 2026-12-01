# L3 — Compte rendu d'incident

> Trame à remplir le jour de l'incident. Notez les heures au fur et à mesure (le journal du plan de
> contrôle et `journalctl` donnent les heures exactes). Une page au maximum.

**Date** : … · **Rédigé par** : Matthieu Colliat · **Durée totale d'indisponibilité** : … min

## 1. Ce qui s'est passé, et comment je l'ai détecté
- **Symptôme observé** (heure, ce que je voyais) : …
- **Détection** : `cloud89-status` → lignes en KO : …
- **Cause identifiée** : …
- **Tenants et services touchés** : …

## 2. Ce que j'ai fait, et en combien de temps

| Heure | Phase | Action (commande) | Résultat |
|---|---|---|---|
| … | Qualifier | `cloud89-status`, `docker ps -a`, `docker logs …` | … |
| … | Contenir | … | … |
| … | Rétablir | … | … |
| … | Vérifier | `cloud89-status`, `tests/test-flux.sh` | tout en OK |

Délai de détection : … min · Délai de rétablissement : … min

## 3. Mes engagements (L1) ont-ils été tenus ?

| Engagement | Promis | Constaté | Tenu ? |
|---|---|---|---|
| Disponibilité | 99 % par mois | … min d'arrêt | … |
| RPO | 15 min | … | … |
| RTO | 5 min après décision | … | … |

## 4. Ce qui m'a manqué, et ce que je change
- **Ce qui m'a ralenti** : …
- **Ce qui aurait permis de le voir plus tôt** : …
- **Ce que je change** (mesure, et à qui elle incombe) : …
