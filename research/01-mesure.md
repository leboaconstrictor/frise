# Mesure d'audience : savoir si les gens reviennent

**Indicateur unique (« étoile polaire ») :** part des personnes ayant créé leur frise qui **rouvrent
l'app d'elles-mêmes dans les 30 jours**.

## 1. Principes (vie privée)

- **Aucun contenu** de la frise n'est jamais mesuré : ni titres, ni notes, ni dates de vie, ni date de
  naissance. Seulement des **noms d'événements** et des **chiffres**. C'est vérifié par un test
  automatique (`tests/parcours.spec.js` : « les statistiques ne contiennent jamais le contenu de la frise »).
- **Aucun cookie**, aucun identifiant. Le seul repère gardé sur l'appareil est la date de première
  ouverture, pour calculer « J1 », « J7 », « J30 ».
- **Refus possible** dans le menu ••• → « Statistiques anonymes ».
- Ces conditions correspondent à l'exemption de consentement prévue par la CNIL pour la mesure
  d'audience strictement anonyme (à faire confirmer avant un lancement public).
- **Rien n'est envoyé aujourd'hui** : l'envoi ne démarre que quand `ANALYTICS.domain` est renseigné
  dans `index.html`. En attendant, les 300 derniers événements restent sur l'appareil
  (console du navigateur : `friseMetrics()`).

## 2. Les événements mesurés

Chaque événement porte aussi : `jour` (J0, J1, J2-7, J8-30, J31+ depuis la 1re ouverture),
`app` (installée / navigateur), `frise` (verticale / horizontale), `exemple` (oui / non).

| Événement | Propriétés | Sert à mesurer |
|---|---|---|
| `Ouverture` (1 fois par jour max) | nombre d'ères et de moments | **Rétention J1 / J7 / J30** |
| `Mise en route : étape` | étape (`1-intro` … `7-eras`) | **Entonnoir** : où les gens décrochent |
| `Mise en route : abandonnée` | étape | Étape qui fait fuir |
| `Mise en route : terminée` | ères, arcs, moments, humeurs | Taux de création de frise, richesse |
| `Élément créé` | type (ère, arc, moment) | Activité |
| `Humeur donnée` | type, via (carte / Pépin) | Usage de la courbe d'humeur |
| `Bilan du mois` | humeur (−2 à +2) | **Rituel mensuel** |
| `Pépin` | conseil (type), action (vu / accepté / ignoré / fermé) | Pépin aide-t-il ou agace-t-il ? |
| `Relire ouvert` | ères | Usage du mode relire |
| `Affiche partagée` | mode (partage / téléchargement) | **Viralité** |
| `Sauvegarde exportée` | nombre d'éléments | Protection des données |
| `Annulation` | — | Erreurs / hésitations |
| `Orientation changée` | vers | Préférence horizontale / verticale |
| `Frise importée` | — | Changement d'appareil |

## 3. Brancher le tableau de bord (5 minutes, à faire par toi)

Outil recommandé : **Plausible** (société européenne, données hébergées dans l'UE, sans cookie ;
abonnement mensuel avec période d'essai — vérifier le tarif actuel sur leur site). Alternatives :
Umami (gratuit si auto-hébergé) ou PostHog (offre gratuite, hébergement UE possible).

1. Créer un compte sur plausible.io, ajouter le site `leboaconstrictor.github.io`.
2. Dans `index.html`, remplacer `const ANALYTICS = { domain: '', …` par `domain: 'leboaconstrictor.github.io'`.
3. Dans Plausible, créer les **objectifs** (Goals → Custom event) : `Ouverture`, `Mise en route : étape`,
   `Mise en route : terminée`, `Bilan du mois`, `Affiche partagée`, `Pépin`, `Relire ouvert`.
4. Créer l'**entonnoir** (Funnels) : `Mise en route : étape` (1-intro) → … → `Mise en route : terminée`
   → `Élément créé` → `Ouverture` avec `jour = J2-7`.
5. Lire la rétention : objectif `Ouverture`, filtré par `exemple = non`, ventilé par la propriété `jour`.

## 4. Lecture des chiffres (repères)

| Question | Où regarder | Bon signe |
|---|---|---|
| La mise en route convainc-t-elle ? | Entonnoir, `terminée` / `1-intro` | > 60 % |
| Où décrochent-ils ? | `abandonnée` par étape | Aucune étape > 20 % des abandons |
| Reviennent-ils ? | `Ouverture` J2-7 et J8-30 / frises créées | J7 > 40 %, J30 > 25 % |
| Le rituel prend-il ? | `Bilan du mois` / utilisateurs actifs du mois | > 50 % |
| Pépin aide-t-il ? | `Pépin` accepté / vu, fermé / vu | accepté > fermé |
| Partagent-ils ? | `Affiche partagée` / frises créées | > 10 % |

Ces seuils sont des repères de départ pour une app de journal, pas des normes : ils serviront à
comparer Frise à elle-même, version après version.
