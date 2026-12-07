# Elements graphiques Play Store

| Fichier | Usage | Statut |
|---|---|---|
| `icon-512.png` | Icône de la fiche | ✅ |
| `feature-graphic-1024x500.png` | Bannière | ✅ |
| `screenshots/` | Captures téléphone | ⏳ |

## Régénérer

```powershell
python tools\make_feature_banner.py
python tools\prepare_screenshots.py
```

Les captures brutes vont dans `screenshots/raw/`, les fichiers normalisés sortent dans `screenshots/`.

## Contraintes Play appliquées

- PNG 24 bits, sans transparence
- côté court ≥ 320 px, côté long ≤ 3840 px
- rapport maximal 2:1 (les captures 20:9 sont complétées par des bandes latérales)
- 2 à 8 captures
