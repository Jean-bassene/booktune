# Semaine 1 — Nettoyage Play : checklist

État au 7 décembre 2026. Cocher au fur et à mesure.

---

## A. Code et manifeste ✅ (fait)

- [x] Suppression de `MANAGE_EXTERNAL_STORAGE` (import via SAF, inutile)
- [x] Suppression de `SYSTEM_ALERT_WINDOW` (aucune superposition)
- [x] Suppression de `READ_MEDIA_AUDIO`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`
- [x] Suppression de `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (remplacé par l'ouverture de l'écran système, sans permission)
- [x] Nettoyage de `AndroidPermissionsService` (plus de demande de stockage/superposition)
- [x] Écran Réglages Android mis à jour (Notifications + info import)
- [x] Suppression des dépendances inutilisées `wakelock_plus` et `flutter_foreground_task`
- [x] Nom d'app unifié en « BookTune »
- [x] Keystore de production généré (`android/app/upload-keystore.jks`)
- [x] `key.properties` créé et ignoré par git
- [x] `build.gradle.kts` lit la signature depuis `key.properties`
- [x] `flutter analyze` sans erreur
- [x] AAB release construit et vérifié
  - fichier : `C:\Users\j1jea\Desktop\BookTune-v1.0.0.aab` (66,68 Mo)
  - SHA-256 : `1B3838FA4C93649AF82051778228B7B2D8DC4E2FBF4D53CB4B185E49BC22B7CD`
  - signé avec `CN=BookTune` (valide jusqu'au 24/04/2054), `jarsigner` : *jar verified*
  - `com.booktune.app`, version 1.0.0 (code 1), minSdk 24, targetSdk 36
  - `bundletool validate` : bundle valide, module `base` complet
  - reconstruction du 08/12/2026 : titres LibriVox nettoyés, « Chapitres », plus de « Chapter N: Chapter N »

### Permissions finales

| Permission | Justification Play |
|---|---|
| `INTERNET` | Catalogue LibriVox + téléchargements |
| `ACCESS_NETWORK_STATE` | État réseau pour les téléchargements |
| `WAKE_LOCK` | Lecture audio écran éteint |
| `FOREGROUND_SERVICE` | Service de lecture |
| `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Lecture audio en arrière-plan |
| `POST_NOTIFICATIONS` | Notification média (Android 13+) |

Aucune permission sensible. Pas de déclaration de permissions spéciales à remplir.

---

## B. Keystore — à sauvegarder MAINTENANT ⚠️

Le fichier `android/app/upload-keystore.jks` et `android/key.properties` sont **la clé de votre app**. Perdus = impossible de mettre à jour l'app (sauf réinitialisation de la clé d'upload via Play, une seule fois).

- [ ] Copier **les deux fichiers** sur un support externe (clé USB, disque, coffre-fort de mots de passe)
- [ ] Copier aussi le mot de passe dans un gestionnaire de mots de passe
- [ ] Ne jamais envoyer ces fichiers sur GitHub ni par e-mail

Commande de sauvegarde (à exécuter une fois) :

```powershell
$dest = "$env:USERPROFILE\Documents\BookTune-keystore-backup"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item "C:\Users\j1jea\Desktop\BookTune-v2\android\app\upload-keystore.jks" $dest
Copy-Item "C:\Users\j1jea\Desktop\BookTune-v2\android\key.properties" $dest
```

---

## C. Compte Play Console — à faire par toi

- [ ] Créer le compte développeur Google Play (25 $ une fois)
- [ ] Vérifier l'identité (pièce d'identité + adresse) — 24 à 48 h
- [ ] Vérifier le numéro de téléphone
- [ ] Accepter le contrat de distribution
- [ ] Renseigner le profil développeur public (nom, e-mail, adresse)
- [ ] Compléter le formulaire fiscal (Algérie : possible, devise par défaut USD)

> Le compte personnel créé après le 13/11/2023 impose **12 testeurs / 14 jours** avant la production (voir section F).

---

## D. Politique de confidentialité — à publier

Fichiers prêts : `docs/privacy.html` (version publiable) et `docs/privacy-policy.md` (source).

- [x] Remplacer le nom du développeur et l'e-mail de contact (Jean Basséne / j1jeanjhon@gmail.com)
- [x] Publier la page en HTTPS public → **https://jean-bassene.github.io/booktune/privacy.html**
- [x] Vérifier que l'URL s'ouvre sans connexion
- [ ] Coller l'URL dans Play Console → Contenu de l'application → Politique de confidentialité
- [ ] Coller la même URL dans le champ « Site web » de la fiche

---

## E. Fiche Play Store

Textes prêts : `docs/play-store-listing.md`.

- [ ] Créer l'app dans Play Console (nom : BookTune : livres audio)
- [ ] Coller description courte et complète
- [x] Icône 512×512 prête (`docs/store/icon-512.png`, sans transparence) → à uploader
- [x] Bannière 1024×500 prête (`docs/store/feature-graphic-1024x500.png`) → à uploader
- [x] 5 captures téléphone normalisées (`docs/store/screenshots/01-…` à `05-…`) → à uploader
- [ ] Choisir la catégorie « Livres et références »
- [ ] Remplir « Classification du contenu » (réponses dans le doc)
- [ ] Remplir « Sécurité des données » → aucune collecte, aucun partage
- [ ] Remplir « Publicités » → non
- [ ] Remplir « Accès à l'application » → toutes les fonctionnalités accessibles sans compte
- [ ] Renseigner l'e-mail de contact

---

## F. Test fermé (obligatoire, compte personnel)

- [ ] Créer une piste **Test fermé** (pas interne : elle ne compte pas)
- [ ] Uploader l'AAB
- [ ] Ajouter 14 ou 15 testeurs par e-mail (marge de sécurité)
- [ ] Récupérer le lien d'inscription et le partager
- [ ] Vérifier que chaque testeur a bien **rejoint le test** puis installé depuis Play
- [ ] Laisser tourner **14 jours consécutifs sans désinscription**
- [ ] Demander l'accès à la production après les 14 jours
- [ ] Répondre aux éventuelles questions de revue (délai habituel ≤ 7 jours)

### Modèle de message aux testeurs

```
Salut ! Je lance BookTune, une app Android de livres audio.
J'ai besoin de toi pour un test fermé Google Play (14 jours).

1. Ouvre ce lien sur ton téléphone Android :
   [LIEN D'INSCRIPTION]
2. Connecte-toi avec le compte Google utilisé sur le Play Store.
3. Appuie sur « Rejoindre le test », puis installe BookTune.
4. Garde l'app installée 14 jours et utilise-la vraiment :
   écoute un livre, change de chapitre, teste l'écran éteint.

⚠️ Ne quitte pas le test avant la fin, sinon le compteur repart à zéro.
Merci beaucoup 🙏
```

---

## G. Après la semaine 1

- Semaine 2–4 : test fermé en cours, corrections de bugs, collecte de retours
- Semaine 5 : demande de production
- Ensuite seulement : AdMob + UMP, Play Billing / RevenueCat, remplacement du faux premium local
