# Audit outillé de Frise — 10 décembre 2026

Tout ce qui suit est **mesuré par des outils** et rejouable :
`cd tests && npm install && npm test` (tests + accessibilité), puis `npm run lighthouse`.
Résultats bruts : `raw/axe/`, `raw/lighthouse/`, `tests/test-results/resultats.json`.

---

## 1. Scores mesurés

### Lighthouse (Chrome, 3 passages, médiane)

| | Performance | Accessibilité | Bonnes pratiques | SEO |
|---|---:|---:|---:|---:|
| **Mobile** (processeur ralenti ×4, réseau 4G lente simulée) | **100** | **100** | **100** | **100** |
| **Ordinateur** | **100** | **100** | **100** | **100** |

Avant corrections : accessibilité **95** sur mobile (contrastes). Un premier passage avait aussi donné
**71** en performance mobile ; il ne s'est reproduit sur aucune des 5 mesures suivantes (probablement
un démarrage à froid de Chrome). Leçon : **toujours mesurer plusieurs fois**.
Suggestions restantes (compression, minification) : elles ne concernent que le serveur de test local ;
GitHub Pages compresse déjà les fichiers en production.

Temps mesurés (mobile simulé) : premier affichage 1,2 s, plus grand élément 1,5 s, aucun décalage de mise en page.
Coût d'un dessin complet de la frise : **2,3 à 2,5 ms** (mesuré dans Safari/WebKit), soit largement
sous les 16 ms d'une image à 60 i/s.

### axe-core (règles WCAG 2.2 A et AA), 6 écrans × 2 appareils (Safari ordinateur, iPhone 13)

Écrans : vue d'ensemble, carte d'édition, mise en route, mode relire, bilan du mois de Pépin, menu.

| | Avant | Après |
|---|---|---:|
| Violations **critiques** | Sur les 12 écrans : un bouton sans nom, 1 à 2 champs sans étiquette | **0** |
| Violations **sérieuses** | Contrastes insuffisants (10 à 12 éléments par écran sur ceux relevés), zone défilante inaccessible au clavier | **0** |

(Le nombre exact avant correction n'a pas été totalisé ; les fichiers de `raw/axe/` reflètent l'état après correction.)

### Tests automatiques (Playwright, moteur WebKit = Safari)

**52 tests, 52 réussis** (1 ignoré volontairement : raccourcis clavier sur iPhone), dont 16 ajoutés avec le filet de sécurité, la promesse et les repères temporels (dates simulées : anniversaire, Nouvel An, trois mois difficiles).

| Test | Ordinateur | iPhone |
|---|:---:|:---:|
| L'app s'ouvre sans erreur | ✅ | ✅ |
| Mise en route complète au clavier et à la souris, puis rechargement | ✅ | ✅ |
| Créer une ère, la nommer, la retrouver après rechargement | ✅ | ✅ |
| Supprimer puis annuler (message « Annuler ») | ✅ | ✅ |
| Supprimer au clavier puis annuler avec ⌘Z | ✅ | — |
| Import d'un fichier abîmé : réparé sans planter | ✅ | ✅ |
| Import d'un fichier qui n'est pas une frise : refusé, rien n'est perdu | ✅ | ✅ |
| Orientation mémorisée après rechargement | ✅ | ✅ |
| **Les statistiques ne contiennent jamais le contenu de la frise** | ✅ | ✅ |
| Pépin ne parle spontanément qu'une fois par jour | ✅ | ✅ |
| **1 000 manipulations aléatoires** (créer, renommer, dater, supprimer, annuler, importer des fichiers corrompus, recharger) : aucune perte, aucune corruption | ✅ | ✅ |
| Annuler restaure exactement l'état précédent, 50 fois de suite | ✅ | ✅ |
| Accessibilité des 6 écrans | ✅ | ✅ |
| Fonctionne **hors ligne** après une première visite (Chromium) | ✅ | |

## 2. Défauts trouvés par les outils, et corrigés

| Trouvé par | Défaut | Correction |
|---|---|---|
| **Manipulations aléatoires** | La date de fin mémorisée (pour décocher « en cours ») était perdue au rechargement : le nettoyage des données l'effaçait. | Conservée. |
| axe | Bouton du message vide (lecteur d'écran : « bouton ») | Caché tant qu'il ne sert pas. |
| axe | Date de naissance du menu et interrupteur « Toujours en cours » sans étiquette | Étiquetés. |
| axe + Lighthouse | Gris secondaire et bleu des liens trop pâles (3,4:1 et 4,3:1 au lieu de 4,5:1) | Gris `#6e6e73`, bleu `#0066cc`. |
| Lighthouse | Boutons bleus en mode sombre : 3,6:1 | Fond de bouton plus profond (`#0062d1`). |
| axe | Texte des boutons d'humeur trop pâle sur fond translucide | Texte en couleur principale. |
| axe | Zone défilante du mode relire inaccessible au clavier | Focusable, avec un rôle et un nom. |
| axe | Texte d'aide de la vue d'ensemble légèrement transparent | Opaque. |
| Tests de parcours | (Erreur de ma part dans le test, pas de l'app) J'attendais 4 chapitres pour une personne ayant quitté Bordeaux à 18 ans ; l'app en propose 3, ce qui est juste. | Test corrigé. |

## 3. Évaluation selon les 10 règles de Nielsen

Gravité : 0 (aucun problème) → 4 (catastrophe). Ce sont des **jugements d'expert**, à confirmer en tests utilisateurs.

| # | Règle | Constat | Gravité |
|---|---|---|:---:|
| 1 | Visibilité de l'état du système | Zoom indiqué (« 9 ans visibles »), ère courante en haut, messages après action. L'enregistrement est silencieux : rien ne dit « tout est sauvegardé ». | 1 |
| 2 | Correspondance avec le monde réel | « Ère » et « moment » sont clairs ; **« arc » et « piste » sont du jargon** : rien ne garantit qu'un utilisateur comprenne ce qu'est un arc. | **3** |
| 3 | Contrôle et liberté | Annuler partout. Mais **fermer la mise en route en cours efface toutes les réponses** déjà saisies. | 2 |
| 4 | Cohérence | Saisie de date unifiée. Le texte d'aide parle de « pincer » sur ordinateur sans trackpad. | 1 |
| 5 | Prévention des erreurs | Confirmation avant de supprimer une piste pleine, refus des dates impossibles. Changer sa date de naissance dans le menu se fait sans confirmation. | 1 |
| 6 | Reconnaître plutôt que se souvenir | Les poignées pour changer les dates n'apparaissent qu'après sélection ; rien ne l'indique. **En portrait, impossible de gérer les pistes** (renommer, supprimer). | 2 |
| 7 | Souplesse et efficacité | Raccourcis clavier (R, O, 0, ⌘Z, +/−) mais introuvables sans les connaître. | 1 |
| 8 | Esthétique et minimalisme | Très bon. Sur l'exemple, deux appels à créer sa frise (lien sous le titre + Pépin). | 1 |
| 9 | Aider à se remettre des erreurs | L'échec d'import s'affiche dans une alerte système, hors du style de l'app. | 1 |
| 10 | Aide et documentation | Aucune aide en dehors des conseils de Pépin. | 2 |
| — | **Accessibilité au-delà d'axe** | Les éléments de la frise (ères, arcs, moments) sont des zones cliquables **non atteignables au clavier ni avec VoiceOver** : un utilisateur non voyant ne peut pas parcourir sa frise. axe ne le détecte pas. | **3** |

## 4. Vérifications VoiceOver à faire sur iPhone (manuelles)

Réglages → Accessibilité → VoiceOver. Pour chaque point : réussi / échoué / remarque.

1. Ouvrir Frise installée sur l'écran d'accueil : VoiceOver annonce-t-il « Frise » puis « Ma vie » ?
2. Balayer jusqu'au dock : chaque bouton est-il annoncé par un nom clair (Dézoomer, Zoomer, Vue d'ensemble, Basculer la frise…, Relire, Ajouter) ?
3. Ajouter → Une ère : la carte s'ouvre-t-elle, et le titre est-il annoncé comme champ modifiable ?
4. Saisir une date dans le champ JJ / MM / AAAA : les « / » ajoutés automatiquement gênent-ils la lecture ?
5. Activer « Toujours en cours » : l'interrupteur annonce-t-il son état ?
6. Choisir une humeur : le bouton choisi est-il annoncé comme sélectionné ?
7. Supprimer : le message « Supprimé · Annuler » est-il lu automatiquement ? Le bouton Annuler est-il atteignable ?
8. Toucher Pépin : son conseil est-il lu ?
9. Mode relire : peut-on passer d'un chapitre à l'autre et entendre le titre, les dates et la note ?
10. **Parcourir la frise elle-même** (les ères, les arcs) : attendu en échec aujourd'hui (voir § 3).
11. Taille de texte maximale (Réglages → Accessibilité → Affichage et taille du texte) : rien ne déborde ?
12. « Réduire les animations » activé : la frise reste-t-elle utilisable, sans mouvement gênant ?
