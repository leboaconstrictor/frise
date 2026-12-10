# Recherche Frise — décembre 2026

Ce dossier remplace les opinions par des preuves. Tout ce qui ne demande pas de vrais utilisateurs est fait.

| Fichier | Contenu | État |
|---|---|---|
| [01-mesure.md](01-mesure.md) | Mesure d'audience sans cookie : événements, rétention J1/J7/J30, entonnoir | ✅ codée dans l'app, ⏳ à brancher (compte Plausible) |
| [02-avis-concurrents.md](02-avis-concurrents.md) | 9 313 avis App Store de 8 apps, 1 413 négatifs classés : pourquoi les gens abandonnent | ✅ |
| [03-recherche.md](03-recherche.md) | Récit de vie, chapitres, écriture, émotions, humeur, nouveaux départs + relecture « psychologie » | ✅ (relecture par un·e psychologue à obtenir) |
| [04-audit.md](04-audit.md) | Lighthouse, axe (WCAG 2.2), 36 tests automatiques, 10 règles de Nielsen, check-list VoiceOver | ✅ (VoiceOver : sur un vrai iPhone) |
| [05-protocole-tests.md](05-protocole-tests.md) | Protocole complet pour 8 testeurs : recrutement, tâches, SUS, test de Pépin, relances | ⏳ à faire passer |
| [06-priorites.md](06-priorites.md) | Les 3 prochains changements, notés et justifiés | ✅ codés et en ligne (effet à mesurer) |

**Résultats clés**
- Lighthouse : **100 / 100 / 100 / 100** sur mobile et ordinateur.
- axe : **0 violation** WCAG 2.2 AA sur 12 écrans (6 écrans × ordinateur et iPhone).
- **52 tests automatiques** (51 sur le moteur de Safari, 1 sur Chromium pour le hors ligne), dont 1 000 manipulations aléatoires sans perte de données.
- Concurrents : on abandonne d'abord pour le **prix** (36 %), la **perte de données** (22 %), les **mises à jour
  qui cassent** (19 %) et l'**IA imposée** (9 %).

Les avis bruts (`raw/avis-*.json|csv`) restent sur l'ordinateur et ne sont pas publiés dans le dépôt :
ce sont des textes écrits par d'autres personnes.

## Refaire l'analyse des avis

```
python3 scripts/collecter_avis.py raw
python3 scripts/classer_avis.py raw
```
