# Pourquoi les gens abandonnent les apps de journal

**Matière brute :** 9 313 avis App Store récents (États-Unis, France, Royaume-Uni), récupérés le
10 décembre 2026 via le flux public d'Apple, pour 8 apps : Day One, Journal (Apple), Journey, Daylio,
DailyBean, Stoic, How We Feel et Finch (bien-être avec mascotte, le meilleur point de comparaison pour Pépin).

**Échantillon analysé :** les **1 413 avis négatifs** (1 à 3 étoiles).
Fichiers : `raw/avis-app-store.json` (tous les avis), `raw/avis-negatifs-classes.csv` (négatifs classés).

**Méthode :** classement par mots-clés en anglais et en français, puis lecture d'échantillons au hasard
dans chaque catégorie pour vérifier que les catégories tiennent. Un avis peut relever de plusieurs raisons.
Limites : le classement par mots-clés produit des faux positifs (ex. « private » classé « vie privée »
alors que l'avis parle d'un achat) ; 21 % des avis ne sont pas classés (hors sujet, autre langue,
avis positifs mal notés). Les ordres de grandeur sont fiables, pas les décimales.

---

## 1. Les raisons d'abandon

| Part des avis négatifs | Raison | Apps les plus touchées |
|---:|---|---|
| **36 %** | Prix, abonnement, paywall | Day One, Journey, Stoic, DailyBean |
| **22 %** | Perte de données, synchronisation, sauvegarde | Day One, Journey, Apple Journal |
| **20 %** | Bugs, plantages, lenteur | Apple Journal, Journey, Stoic |
| **19 %** | Mise à jour qui casse ou change tout | Day One (redesign), DailyBean |
| **9 %** | IA imposée ou qui « lit » le journal | Day One (52 avis), Stoic (34) |
| **8 %** | Facturé malgré l'essai, désabonnement difficile | Journey, Stoic, Day One |
| **8 %** | Impossible d'exporter, de changer d'app ou de téléphone | Day One, Journey, Apple Journal |
| **7 %** | Publicités (jusqu'à devoir regarder une pub pour noter son humeur) | DailyBean |
| **4 %** | Page blanche : ne pas savoir quoi écrire | Stoic, Day One |
| **4 %** | Ton infantilisant, culpabilisation, « positivité toxique » | Daylio, Finch |
| **2 %** | Des **années** de souvenirs perdues d'un coup | Journey, Day One |
| **2 %** | Changement de téléphone : tout a disparu | Day One, Journey, Daylio |

**Satisfaction récente** (moyenne des avis récents, à comparer aux notes historiques affichées sur
l'App Store, toutes autour de 4,7–4,9) :

| App | Moyenne récente | Part de négatifs |
|---|---:|---:|
| Day One | **3,97** | 28 % |
| Journey | 4,13 | 21 % |
| Stoic | 4,25 | 19 % |
| DailyBean | 4,43 | 13 % |
| Apple Journal | 4,44 | 15 % |
| Daylio | 4,65 | 8 % |
| **Finch (mascotte)** | **4,65** | **9 %** |
| How We Feel | 4,68 | 8 % |

Day One, le leader historique, est en net recul : passage à l'abonnement, refonte, IA activée par défaut.

## 2. Ce que les avis disent vraiment (résumés de lecture)

- **La colère vient de la trahison, pas du prix.** Les avis les plus durs viennent de gens qui
  avaient payé une fois et à qui on impose ensuite un abonnement, ou qui ont été prélevés avant
  la fin d'un essai gratuit. Payer ne choque pas ; changer les règles en cours de route, si.
- **Perdre son journal est irréparable.** Plusieurs personnes racontent avoir perdu un an et demi,
  deux ans de souvenirs après une mise à jour ou un changement de téléphone, souvent alors que
  l'app affichait « synchronisé ». La confiance ne revient jamais.
- **Une mise à jour peut détruire un rituel.** Un utilisateur de Stoic explique que le widget
  supprimé était justement ce qui le faisait revenir chaque jour.
- **L'IA dans un journal intime est vécue comme une intrusion.** Le rejet est fort chez Day One :
  IA activée sans consentement, impression qu'on « lit » ses entrées.
- **La mascotte n'est pas le problème.** Finch, entièrement construit autour d'un petit oiseau, a
  l'un des meilleurs niveaux de satisfaction. Les reproches de ton visent la **positivité forcée**
  (Daylio) et la **culpabilisation** (séries à ne pas casser), pas le fait d'avoir un personnage.
- **La page blanche existe.** Des utilisateurs d'Apple Journal et de Stoic demandent des idées
  pour les jours « banals » : un guide qui pose une bonne question a sa place.

## 3. Ce que ça implique pour Frise

| Constat | Où en est Frise | À faire |
|---|---|---|
| Le modèle payant est la 1re source de colère | Gratuit, rien n'est encore décidé | **Promesse écrite** : la frise, les ères, les arcs, les moments et l'export resteront gratuits pour toujours. Jamais de publicité. Jamais de fonction retirée pour la rendre payante. Si abonnement : uniquement pour du nouveau (synchro iCloud, photos), essai sans prélèvement automatique. |
| Perdre ses données est irréparable | Données seulement sur l'appareil ; export manuel ; Pépin rappelle de sauvegarder | Tests automatiques « aucune perte de données » (fait, voir `04-audit.md`). À terme : synchro iCloud chiffrée dans l'app native. Dire clairement où sont les données. |
| Les mises à jour cassent les habitudes | Aucun test jusqu'ici | Suite de tests de non-régression avant chaque publication (faite). Ne jamais retirer ce qui fait revenir (bilan du mois, Ce jour-là). |
| L'IA est vécue comme une intrusion | Aucune IA | **En faire un argument** : « Aucune IA ne lit ta frise. Rien ne quitte ton téléphone. » |
| Mascotte : oui, culpabilisation : non | Pépin ne culpabilise pas, pas de série | Garder cette règle : **jamais de série, jamais de reproche**. Réponses sobres aux humeurs difficiles (déjà le cas : « Merci de me le dire. C'est noté, ça compte aussi. »). |
| Page blanche | Pépin pose des questions (trous, ères sans note, bilan du mois) | Valider en tests utilisateurs que ces questions aident sans agacer. |
| Changement de téléphone | Export / import | Expliquer la marche à suivre dans l'app (Pépin pourrait le proposer). |
