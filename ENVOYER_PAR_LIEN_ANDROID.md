#  Envoyer MédiBot par lien à des utilisateurs Android — Guide Pratique

Ce guide explique, étape par étape, comment passer du code source (ce ZIP) à
**un lien que n'importe qui peut ouvrir sur son téléphone Android pour installer l'app**,
sans passer par le Play Store.

---

## Vue d'ensemble du chemin

```
Code Flutter (ce ZIP)
      │
      ▼  flutter build apk
Fichier .apk (≈15-25 Mo)
      │
      ▼  upload sur un hébergeur de fichiers
Lien de téléchargement public
      │
      ▼  tu partages le lien
L'utilisateur clique, télécharge, installe
```

---

## ÉTAPE 1 — Générer le fichier APK

Sur ta machine (avec Flutter installé) :

```bash
cd medibot/frontend
flutter pub get
flutter build apk --release
```

Le fichier généré se trouve ici :
```
medibot/frontend/build/app/outputs/flutter-apk/app-release.apk
```

Renomme-le pour que ce soit clair pour les utilisateurs :
```bash
cp build/app/outputs/flutter-apk/app-release.apk medibot-v1.0.apk
```

**Si tu n'as pas Flutter installé localement**, deux options :
- Installer Flutter (https://flutter.dev/docs/get-started/install) — gratuit, prend 15-20 min
- Utiliser un service CI comme **Codemagic** (https://codemagic.io) qui build l'APK dans le cloud à partir de ton code, sans rien installer chez toi (plan gratuit disponible)

---

## ÉTAPE 2 — Héberger le fichier APK pour avoir un lien

Un APK ne peut pas être envoyé par email classique (souvent bloqué comme pièce jointe "exécutable"). Il faut un lien de téléchargement. Trois options simples :

### Option A — Google Drive (la plus simple, gratuite)

1. Va sur [drive.google.com](https://drive.google.com)
2. Glisse ton fichier `medibot-v1.0.apk`
3. Clic droit sur le fichier → **Partager** → **Obtenir le lien**
4. Change l'accès en **"Tous les utilisateurs disposant du lien"**
5. Copie le lien — il ressemble à :
   ```
   https://drive.google.com/file/d/1AbCdEfGhIjKlMnOp/view?usp=sharing
   ```

 Sur Drive, l'utilisateur doit cliquer sur l'icône de téléchargement  en haut à droite après avoir ouvert le lien (l'aperçu seul ne télécharge pas).

### Option B — WeTransfer (pas de compte requis)

1. Va sur [wetransfer.com](https://wetransfer.com)
2. Ajoute le fichier APK
3. Choisis "Obtenir un lien" (pas besoin d'email destinataire)
4. Tu reçois un lien valable 7 jours, partageable à volonté pendant cette période

### Option C — Hébergement permanent avec page de téléchargement (le plus pro)

Si tu veux un lien permanent et une belle page d'accueil :

1. Crée un compte gratuit sur [Netlify](https://netlify.com)
2. Crée un petit dossier avec :
   - `index.html` (page de présentation, voir modèle ci-dessous)
   - `medibot-v1.0.apk` (le fichier)
3. Glisse-dépose le dossier sur Netlify ("Deploy manually")
4. Tu obtiens une URL du type `https://medibot-cameroun.netlify.app`
5. Le lien de téléchargement direct sera `https://medibot-cameroun.netlify.app/medibot-v1.0.apk`

**Modèle de page `index.html` minimaliste** :
```html
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>MédiBot Cameroun — Télécharger</title>
<style>
  body { font-family: Arial; text-align: center; padding: 40px 20px; background: #F5F7FA; }
  .logo { font-size: 60px; }
  h1 { color: #0057B8; }
  .btn { display: inline-block; background: #00A878; color: white; padding: 16px 32px;
         border-radius: 12px; text-decoration: none; font-weight: bold; margin-top: 20px; }
  .note { color: #6B7280; font-size: 13px; margin-top: 30px; max-width: 400px; margin-left: auto; margin-right: auto; }
</style>
</head>
<body>
  <div class="logo"></div>
  <h1>MédiBot Cameroun</h1>
  <p>Assistant médical intelligent multilingue</p>
  <a class="btn" href="medibot-v1.0.apk" download> Télécharger l'application (Android)</a>
  <p class="note">
     Après téléchargement, ouvrez le fichier et autorisez "Sources inconnues"
    si Android le demande. Cette app est uniquement informative et ne remplace
    pas l'avis d'un médecin.
  </p>
</body>
</html>
```

---

## ÉTAPE 3 — Envoyer le lien aux utilisateurs Android

### Message type pour WhatsApp / SMS

```
 MédiBot Cameroun est disponible !

Assistant médical intelligent en français, anglais, fulfuldé,
ewondo, bulu, bassa et haoussa.

 Télécharger : [TON_LIEN_ICI]

Comment installer :
1. Cliquez sur le lien ci-dessus
2. Téléchargez le fichier .apk
3. Ouvrez-le — si Android bloque, allez dans
   Paramètres > Sécurité > "Autoriser cette source"
4. Installez et lancez MédiBot

 Usage informatif uniquement, ne remplace pas un médecin.
```

### Message type pour Email

```
Objet : MédiBot Cameroun — Votre application est prête

Bonjour,

Voici le lien pour installer MédiBot Cameroun sur votre téléphone Android :

 [TON_LIEN_ICI]

Instructions :
1. Ouvrez ce lien depuis votre téléphone Android (pas depuis un ordinateur)
2. Téléchargez le fichier
3. Une fois téléchargé, appuyez sur le fichier pour l'installer
4. Si Android affiche un avertissement "Source inconnue", appuyez sur
   "Paramètres" puis activez l'autorisation pour cette installation
5. L'application MédiBot apparaîtra sur votre écran d'accueil

 Cette application est un outil d'orientation médicale informatif.
Elle ne remplace jamais la consultation d'un professionnel de santé.

Cordialement,
L'équipe MédiBot Cameroun
```

---

## ÉTAPE 4 — Ce que voit l'utilisateur Android (étape par étape)

1. Il ouvre ton lien dans Chrome sur son téléphone
2. Il télécharge le fichier `.apk` (apparaît dans ses notifications)
3. Il appuie sur la notification de téléchargement
4. Android affiche : **"Pour votre sécurité, votre téléphone n'est actuellement pas autorisé à installer des applications inconnues depuis cette source"**
5. Il appuie sur **"Paramètres"** dans cette boîte de dialogue
6. Il active le interrupteur **"Autoriser depuis cette source"**
7. Il revient en arrière (bouton retour) → l'installation se relance automatiquement
8. Il appuie sur **"Installer"**
9. L'app MédiBot apparaît dans son tiroir d'applications

Cette étape de sécurité (Sources inconnues) n'apparaît qu'**une seule fois** par source de téléchargement — les futures mises à jour depuis le même lien ne redemanderont pas cette autorisation.

---

## Limitations à connaître

- **Pas de mises à jour automatiques** : si tu publies une nouvelle version, tu dois renvoyer le nouveau lien à tout le monde. Le Play Store gère ça automatiquement, un lien direct non.
- **Avertissement Google Play Protect** : certains téléphones scannent l'APK et affichent "App non vérifiée" — c'est normal pour une app hors Play Store, l'utilisateur peut continuer en toute sécurité s'il te fait confiance.
- **Pour une vraie distribution à grande échelle**, il vaudra mieux publier sur le Google Play Store (nécessite un compte développeur à 25$ une seule fois) — mais pour des tests, des proches, ou un déploiement pilote dans une zone du Cameroun, le lien direct suffit très bien.

---

## Résumé express (si tu es pressé)

```bash
# 1. Builder
cd medibot/frontend && flutter build apk --release

# 2. Récupérer le fichier
# → build/app/outputs/flutter-apk/app-release.apk

# 3. Uploader sur Google Drive, partager en "Tous les utilisateurs avec le lien"

# 4. Envoyer le lien Drive par WhatsApp avec les instructions d'installation ci-dessus
```
