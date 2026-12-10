# Les 3 changements à faire ensuite — et pourquoi ceux-là

**Mise à jour du 10 décembre 2026 : les trois changements sélectionnés (C, A, B) sont codés, testés et en ligne**
(`tests/pepin.spec.js`). Leur effet réel reste à mesurer (`01-mesure.md`) et à vérifier en tests utilisateurs (`05`).

À l'origine, ce document était une proposition à valider. Chaque candidat est rattaché à une
**preuve** trouvée dans ce dossier, et noté avec la grille **RICE** :
**Portée** (part des utilisateurs touchés, sur 10) × **Impact** (0,5 faible → 3 massif)
× **Confiance** (50 %, 80 %, 100 %) ÷ **Effort** (jours de travail).

## 1. Les candidats

| Candidat | Preuve | Portée | Impact | Confiance | Effort | **Score** |
|---|---|---:|---:|---:|---:|---:|
| **A. Promesse de confiance visible** : « Gratuit pour toujours, sans pub, sans IA, tes données restent sur ton téléphone » — dans la mise en route, le menu et la page de partage | Avis négatifs : prix 36 %, IA 9 %, pubs 7 % ; Day One recule à 3,97 (`02`) | 10 | 1 | 80 % | 0,5 | **16** |
| **B. Repères temporels** : Pépin parle le jour de ton anniversaire et au Nouvel An (« Une nouvelle année de ta vie commence : comment s'appellera ce chapitre ? »), et demande ce qui a marqué **le début** de chaque ère | Effet nouveau départ (Dai, Milkman & Riis 2014) ; souvenirs concentrés aux débuts de chapitres (Thomsen 2011) (`03`) | 10 | 2 | 80 % | 1,5 | **10,7** |
| **C. Filet de sécurité humeur** : après 3 humeurs « Très dur » d'affilée, Pépin mentionne avec douceur le 3114 | Relecture psychologique (`03` § 8) | 1 | 3 | 100 % | 0,5 | 6 |
| D. Frise navigable au clavier et avec VoiceOver (vue liste accessible) | Nielsen + accessibilité, gravité 3 (`04` § 3) | 1 | 3 | 100 % | 3 | 1 |
| E. Renommer « arc » et « piste » | Nielsen, gravité 3 (`04`) — **mais non prouvé** | 10 | 1 | 50 % | 0,5 | 10 |
| F. Ne pas perdre les réponses en fermant la mise en route | Nielsen, gravité 2 (`04`) | 3 | 1 | 80 % | 0,5 | 4,8 |
| G. Synchronisation iCloud chiffrée | Perte de données 22 % des avis (`02`) | 10 | 3 | 80 % | 20+ (app native) | 1,2 |

## 2. La sélection

### 1️⃣ C — Le filet de sécurité (hors classement : obligatoire)
Son score RICE est bas parce qu'il touche peu de monde, mais c'est une question de **responsabilité**,
pas de croissance. Une app qui enregistre l'humeur doit réagir quand quelqu'un dit aller très mal,
plusieurs fois de suite. Coût : une demi-journée. **À faire avant tout lancement public**, et à faire
relire par un ou une psychologue.

### 2️⃣ A — La promesse de confiance
Le meilleur rapport effet / effort. Les avis concurrents montrent que la colère vient de la **trahison**
(fonction retirée, abonnement imposé, IA activée sans demander). Frise ne fait rien de tout ça :
**il faut le dire**, et l'écrire comme un engagement. C'est un argument d'acquisition (bouche-à-oreille,
fiche App Store) et de rétention (confiance). Mesure : taux de `Mise en route : terminée`.

### 3️⃣ B — Les repères temporels
Directement au service de l'**indicateur clé** (retour spontané à 30 jours) : l'anniversaire et le Nouvel
An sont les moments où les gens sont le plus enclins à prendre du recul sur leur vie, donc à rouvrir
Frise. La question sur le début des ères exploite ce que la recherche dit de la mémoire : c'est là que
les souvenirs précis se concentrent. Mesure : `Pépin` (accepté / vu) pour ces conseils, et `Ouverture`
autour des anniversaires.

### Écartés pour l'instant
- **E (renommer « arc »)** : bon score, mais confiance à 50 % — on ne renomme pas sur une intuition.
  **Le test utilisateurs tranchera** (tâche T3 et question « que signifie arc ? », `05`).
- **D (accessibilité de la frise)** : important, mais 3 jours de travail ; à planifier juste après.
- **G (synchronisation)** : indispensable à terme, mais relève de l'app native.

## 3. Ce que ça ne change pas

Ces trois changements ne remplacent pas les tests utilisateurs. Ils sont les meilleurs paris
**d'après les preuves disponibles sans utilisateurs** ; les tests (`05`) et la mesure (`01`) diront
s'ils ont l'effet attendu.
