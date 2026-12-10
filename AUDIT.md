# Audit de Frise — décembre 2026

Objectif : faire de Frise une des apps de journaling les plus pertinentes et les plus utilisées.
L'audit couvre le code, l'expérience, la fiabilité des données, la vie privée, l'accessibilité,
la performance et surtout la **rétention** (pourquoi on revient), qui est le vrai enjeu d'une app de journal.

---

## 1. Verdict

**Le cœur est solide et différenciant.** La frise en ruban, le zoom progressif, la version verticale
en portrait, la courbe d'humeur et le mode relire forment une expérience qu'aucun concurrent
n'offre aujourd'hui (Life Plot a disparu de l'App Store, les autres apps n'ont ni avis ni vrai design).

**Les faiblesses étaient ailleurs :**
1. on pouvait **perdre ses données** (aucune annulation, stockage fragile sur iPhone) ;
2. **rien ne faisait revenir** l'utilisateur une fois sa frise remplie ;
3. quelques défauts de **vie privée** et d'**accessibilité**.

Les points 1 et 3 sont corrigés. Le point 2 est largement traité avec Pépin, le bilan du mois
et l'affiche à partager ; la suite (notifications, widgets) demande l'app native.

---

## 2. Problèmes trouvés et corrections

Gravité : 🔴 critique · 🟠 importante · 🟡 mineure

### Données et fiabilité

| | Problème | Correction |
|---|---|---|
| 🔴 | Aucune annulation : une suppression (bouton ou touche Effacer) était définitive. | **Annuler partout** : ⌘Z / Ctrl+Z, et un message « Supprimé · Annuler » après chaque suppression. Historique de 80 étapes ; une rafale de frappes compte pour une étape. |
| 🔴 | Sur iPhone, Safari peut **effacer les données** d'un site non installé au bout de 7 jours sans visite. | Demande de stockage persistant au navigateur, Pépin pousse à **installer l'app** et à **sauvegarder** (rappel tous les 30 jours dès 6 éléments). |
| 🟠 | Un fichier importé mal formé (date impossible, piste manquante) pouvait **faire planter** l'app. | Nouvelle fonction de nettoyage : ce qui est invalide est écarté, ce qui est réparable est réparé (piste disparue → première piste, fin avant début → corrigée, dates impossibles comme 2001-13-45 refusées). |
| 🟠 | Si l'enregistrement échouait (stockage plein, navigation privée), **personne n'était prévenu**. | Pépin prévient immédiatement et propose d'exporter. |
| 🟡 | L'export s'appelait toujours `ma-frise.json` (écrasement des anciennes sauvegardes). | Le fichier est daté : `ma-frise-2026-12-10.json`. |
| 🟡 | Remplacer sa frise par la mise en route ou un import était irréversible. | Les deux sont annulables. |

### Vie privée (RGPD)

| | Problème | Correction |
|---|---|---|
| 🟠 | La police Inter était chargée depuis **les serveurs de Google**, ce qui leur transmet l'adresse IP de chaque visiteur (point déjà sanctionné en Europe). | Supprimé. La police système d'Apple (SF Pro) est utilisée ; rien ne quitte l'appareil. Bonus : chargement plus rapide et 100 % hors ligne. |
| ✅ | Aucune donnée personnelle n'est envoyée nulle part : tout reste sur l'appareil. | À garder comme **argument marketing central**. |

### Accessibilité

| | Problème | Correction |
|---|---|---|
| 🟠 | Le zoom de la page était **bloqué** sur mobile (gênant pour les malvoyants). | Débloqué ; seul le pincement sur la frise est intercepté (pour zoomer dans le temps). Les champs font 16 px pour éviter le zoom automatique de Safari. |
| 🟡 | Pas de contour visible en navigation au clavier. | Contour bleu sur l'élément actif. |
| 🟡 | Les animations ignoraient le réglage « Réduire les animations ». | Respecté : animations quasi instantanées si activé. |
| 🟡 | Les messages (conseils, confirmations) n'étaient pas annoncés aux lecteurs d'écran. | Zones « live » pour Pépin et les messages. |

### Performance

| | Problème | Correction |
|---|---|---|
| 🟡 | La frise était redessinée à **chaque mouvement** de souris ou de doigt (jusqu'à plusieurs fois par image). | Un seul dessin par image pendant les gestes. |
| 🟡 | Les largeurs de texte étaient recalculées à chaque dessin. | Mises en cache. |
| 🟡 | L'app pouvait garder une ancienne version jusqu'à 10 minutes. | Corrigé (revalidation à chaque ouverture). |

### Partage et découvrabilité

| | Problème | Correction |
|---|---|---|
| 🟠 | Un lien Frise partagé (iMessage, WhatsApp…) s'affichait sans titre ni image. | Aperçus de lien ajoutés (titre, description, image). |
| 🟠 | Aucun moyen de montrer sa frise : zéro viralité. | **Affiche à partager** (menu ••• → Partager ma frise) : une image 1080×1350, format Instagram, avec le ruban de ta vie et la signature Pépin. Sur iPhone, elle s'ouvre directement dans le menu de partage. |

---

## 3. Rétention : ce qui fait revenir

Le risque n°1 d'une frise de vie : **on la remplit une fois, puis on l'oublie.** Les apps de journal
qui marchent (Day One, Daylio, BeReal…) ont toutes un **rituel**. Ajouts :

### Pépin, la mascotte
Un petit point coloré avec un visage, qui cligne des yeux, respire, et **prend la couleur de l'ère
que tu regardes**. Son expression change (content, triste, surpris, pensif) selon ce qu'il te dit
ou l'humeur que tu donnes. Il propose **un seul conseil à la fois**, le plus utile du moment :

| Priorité | Conseil | Pourquoi |
|---|---|---|
| 100 | « Coucou, moi c'est Pépin ! On dessine ta frise ? » (sur l'exemple) | Conversion vers la mise en route |
| 95 | Installer l'app sur l'écran d'accueil (iPhone) | Données protégées, usage quotidien |
| 90 | **Ce jour-là** : un souvenir d'il y a X ans | Raison émotionnelle de revenir |
| 85 | Ajouter sa première ère (frise vide) | Débloquer le départ |
| 80 | **Bilan du mois** : « Comment s'est passé novembre ? » + 5 humeurs en un geste | **Le rituel mensuel** |
| 70 | Sauvegarder sa frise (tous les 30 jours) | Ne rien perdre |
| 50 | « Comment as-tu vécu *cette ère* ? » | Nourrir la courbe d'humeur |
| 45 | « Je ne vois rien entre 2012 et 2014… » (trous ≥ 2 ans) | Compléter la frise |
| 40 | Écrire une phrase sur une ère sans note | Profondeur du journal |
| 30 | Ajouter des moments marquants | Densité |
| 20 | Relire sa vie comme un livre | Découvrir une fonction |
| 15 | Créer l'affiche à partager | Viralité |

Règles anti-agacement : **un seul conseil spontané par jour**, et seulement s'il est utile
(priorité ≥ 40). Un conseil fermé ne revient pas avant 7 jours (certains jamais).
Le reste du temps, un petit point bleu sur Pépin signale qu'il a quelque chose à dire.

### Bilan du mois
Entre le 24 et le 6 du mois suivant, Pépin demande comment s'est passé le mois.
Un geste suffit : l'humeur est enregistrée comme un moment « Bilan de novembre »,
la courbe d'humeur se remplit toute seule au fil des mois, et Pépin propose d'ajouter un mot.
C'est le **rituel léger** qui transforme une frise statique en journal vivant.

---

## 4. Ce qui reste à faire (par ordre d'impact)

### Indispensable pour une vraie app (version native iOS)
1. **Notifications** : bilan du mois, « Ce jour-là ». C'est le levier de rétention n°1, impossible
   à faire de façon fiable en web sur iPhone.
2. **Widgets** écran d'accueil et écran verrouillé : « Ce jour-là », mini-ruban « tu es ici ».
3. **Photos** : une photo par moment et par ère, suggestions depuis la photothèque (dates, lieux).
4. **Synchronisation iCloud** chiffrée + **verrouillage Face ID** (un journal intime doit être protégé).

### Améliorations web à court terme
5. **Recherche** dans la frise (titres et notes).
6. **Navigation au clavier** dans la frise (passer d'un élément à l'autre avec Tab) pour l'accessibilité complète.
7. **Notes plus riches** : listes, citations, et une date précise pour chaque phrase.
8. **Gestion des pistes en portrait** (aujourd'hui, on les renomme depuis la version paysage).
9. Étiquettes masquées quand beaucoup d'arcs commencent la même année : regrouper en « +3 ».

### Croissance
10. **Mesurer** : sans statistiques, impossible de savoir si les gens reviennent. Ajouter une mesure
    d'audience respectueuse de la vie privée (sans cookie, hébergée en Europe : Plausible, Matomo)
    sur les seuls événements clés : frise créée, bilan du mois rempli, retour à J+7 / J+30.
11. **Test utilisateurs** : 10 à 20 personnes. Questions clés : ont-elles fini la mise en route ?
    Sont-elles revenues pour le bilan du mois ? Ont-elles partagé l'affiche ?
12. **Modèle freemium** : frise gratuite ; abonnement pour la synchro iCloud, les photos,
    l'affiche haute définition et les thèmes de couleur.

---

## 5. Fichiers

- `index.html` : l'app (une seule page, sans dépendance externe).
- `sw.js` : fonctionnement hors ligne et mises à jour.
- `manifest.webmanifest`, `icons/` : installation sur l'écran d'accueil.
- `v1-brouillon.html` : la toute première version, gardée pour comparaison.
