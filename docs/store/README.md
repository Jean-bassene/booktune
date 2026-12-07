# Elements graphiques Play Store

| Fichier | Usage | Statut |
|---|---|---|
| `icon-512.png` | Icône de la fiche | ✅ |
| `feature-graphic-1024x500.png` | Bannière | ✅ |
| `screenshots/01-bibliotheque.png` | Ma Bibliothèque (livres ajoutés) | ✅ |
| `screenshots/02-lecteur.png` | Lecteur plein écran (Zadig, Voltaire) | ✅ |
| `screenshots/03-explorateur.png` | Catalogue LibriVox filtré français | ✅ |
| `screenshots/04-livre.png` | Fiche d'un livre (Contes de Perrault) | ✅ |
| `screenshots/05-ambiances.png` | Ambiances sonores | ✅ |

Captures brutes conservées dans `screenshots/raw/` (1080×2418, barré d'état inclus).

## Régénérer

```powershell
python tools\make_feature_banner.py        # bannière 1024x500
python tools\prepare_screenshots.py        # normalise screenshots/raw -> screenshots/
```

`prepare_screenshots.py` rogne la barre d'état Android (100 px) et complète la
largeur par réplication du bord pour respecter le ratio 2:1 sans couture
visible. Option `--no-crop` pour garder la barre d'état.

## Captures sur téléphone

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell wm size 1080x2418     # rendu 3x pour des captures nettes
& $adb shell wm density 480
& $adb shell screencap -p /sdcard/shot.png
& $adb pull /sdcard/shot.png docs\store\screenshots\raw\0N_nom.png
& $adb shell wm size reset         # à la fin
& $adb shell wm density reset
```

Les taps `adb shell input tap` restent en coordonnées **physiques** (720×1612)
quand la taille est forcée : ne pas oublier le facteur 2/3.

## Contraintes Play appliquées

- PNG 24 bits, sans transparence
- côté court ≥ 320 px, côté long ≤ 3840 px
- rapport maximal 2:1
- 2 à 8 captures
