# Frise pour iOS (SwiftUI)

L'app native de Frise. Elle reprend tout le web (ères, arcs, moments, courbe d'humeur, Pépin,
filet de sécurité, repères temporels, mise en route, mode relire, affiche, export/import),
avec ce que le natif fait mieux :

| | Web | iOS natif |
|---|---|---|
| Enregistrement | `localStorage` (peut être effacé par Safari) | Fichier de l'app, écriture atomique, **copie de secours quotidienne (14 jours)**, reprise automatique si le fichier est abîmé |
| Dates | Champ masqué JJ/MM/AAAA | Sélecteurs de date d'iOS |
| VoiceOver | Frise non parcourable (audit, gravité 3) | **Chaque ère, arc et moment visible est un bouton annoncé** (« Ère « Enfance », de mars 1997 à septembre 2009, vécue : Bien ») |
| Pistes en portrait | Impossible à gérer | Légende touchable + section Pistes du menu (renommer, couleur, réordonner, supprimer) |
| Mise en route | Fermer efface les réponses | Les réponses restent pendant toute la session |
| Compatibilité | — | Lit et écrit **le même JSON** que le web : on passe de l'un à l'autre par export/import |

Aucune connexion réseau, aucune statistique : le manifeste de confidentialité (`App/PrivacyInfo.xcprivacy`) déclare zéro donnée collectée.

## Organisation

```
Package.swift          paquet Swift : compile et se teste sans Xcode
Sources/FriseKit/      le cœur, sans interface : dates, modèle, lecture tolérante, Pépin, mise en route, enregistrement
Sources/FriseUI/       l'interface SwiftUI : frise (Canvas), fiche, Pépin, mise en route, relire, affiche, menu
Tests/                 41 tests (Swift Testing) + captures d'écran
App/                   le point d'entrée de l'app iOS, l'icône, le manifeste de confidentialité
project.yml            description du projet Xcode (XcodeGen)
```

## Tester (sans Xcode)

```
./scripts/test.sh
SNAPSHOT_DIR=/un/dossier ./scripts/test.sh     # enregistre aussi des captures de la frise
```

## Lancer sur iPhone (il faut Xcode)

1. Installer **Xcode** depuis l'App Store (≈ 15 Go), l'ouvrir une fois pour accepter la licence et installer le simulateur iOS.
2. `sudo xcode-select -s /Applications/Xcode.app`
3. `brew install xcodegen && cd ios && xcodegen` → crée `Frise.xcodeproj`
4. Ouvrir `Frise.xcodeproj`, choisir un iPhone (simulateur ou le tien branché), ▶︎.
   Sur ton propre iPhone : Xcode → Réglages → Comptes → ajouter ton identifiant Apple, puis
   dans la cible Frise → Signing → choisir ton équipe et remplacer `app.frise.Frise` par un identifiant à toi.
   Gratuit, mais l'app expire au bout de 7 jours ; pour TestFlight et l'App Store : Apple Developer Program, 99 €/an.

## Ce qui n'est pas encore vérifié

- Rien n'a encore tourné **dans le simulateur ni sur un iPhone** (Xcode absent) : le code compile pour macOS
  et les vues sont rendues en images dans les tests, mais les gestes (pincer, glisser), les feuilles,
  les menus et le clavier sont à essayer en vrai.
- VoiceOver : à vérifier sur appareil avec la check-list de `research/04-audit.md` § 4.
- Prochaines étapes natives : synchronisation iCloud (chiffrée), widget « Il y a X ans aujourd'hui »,
  notifications locales pour le bilan du mois et l'anniversaire (sans serveur).
