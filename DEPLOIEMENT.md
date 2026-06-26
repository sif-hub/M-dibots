#  MédiBot Cameroun — Guide de Déploiement & Distribution

## Vue d'ensemble des options

| Plateforme | Fichier à distribuer | Comment partager |
|------------|---------------------|-----------------|
|  Android | `medibot.apk` | Email, WhatsApp, lien de téléchargement |
|  Windows | `medibot_setup.exe` | Email, lien de téléchargement |
|  Web | URL publique | Partager le lien |
|  iOS | App Store | Via Apple Developer Program |

---

##  PARTIE 1 — ANDROID (APK)

### Étape 1 — Configurer l'identifiant de l'app

Ouvrir `frontend/android/app/build.gradle` et modifier :

```gradle
android {
    defaultConfig {
        applicationId "cm.medibot.cameroun"  // ← Votre identifiant unique
        minSdkVersion 21
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
    }
}
```

### Étape 2 — Créer une clé de signature (une seule fois)

```bash
cd frontend

# Générer la clé (garder le fichier .jks en sécurité !)
keytool -genkey -v \
  -keystore android/app/medibot-release.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias medibot

# Il vous demandera :
# - Mot de passe keystore : ex: MediBotPass2024
# - Nom et prénom : ex: MédiBot Cameroun
# - Organisation : ex: MédiBot
# - Ville : ex: Yaounde
# - Pays : ex: CM
```

### Étape 3 — Configurer la signature

Créer le fichier `frontend/android/key.properties` :

```properties
storePassword=MediBotPass2024
keyPassword=MediBotPass2024
keyAlias=medibot
storeFile=medibot-release.jks
```

Modifier `frontend/android/app/build.gradle` :

```gradle
// Ajouter AVANT android { }
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    // ...
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
        }
    }
}
```

### Étape 4 — Configurer l'URL du backend pour production

Modifier `frontend/lib/services/api_service.dart` :

```dart
// Pour production (remplacer par votre vrai domaine ou IP)
const String kBaseUrl = 'https://api.votredomaine.com/api/v1';

// Pour test local sur téléphone (remplacer par votre IP)
// const String kBaseUrl = 'http://192.168.1.X:8000/api/v1';
```

### Étape 5 — Builder l'APK

```bash
cd frontend

# APK simple (à partager directement)
flutter build apk --release

# Le fichier est ici :
# frontend/build/app/outputs/flutter-apk/app-release.apk

# Renommer l'APK
cp build/app/outputs/flutter-apk/app-release.apk medibot-v1.0.apk
```

### Étape 6 — Partager l'APK

**Par Email :**
```
Objet: MédiBot Cameroun - Application Mobile

Bonjour,
Veuillez trouver en pièce jointe l'application MédiBot Cameroun v1.0

 Instructions d'installation :
1. Téléchargez le fichier medibot-v1.0.apk
2. Sur votre téléphone Android, allez dans :
   Paramètres → Sécurité → Activer "Sources inconnues"
   (ou "Installer des apps inconnues" selon le modèle)
3. Ouvrez le fichier APK pour installer
4. Accordez les permissions demandées
5. Lancez MédiBot depuis votre écran d'accueil

L'app fonctionne en mode démo sans connexion internet.

 Cette application est uniquement informative.
```

**Par WhatsApp/Telegram :**
- Envoyer directement le fichier .apk
- Accompagner du message d'instructions ci-dessus

**Par lien de téléchargement (Google Drive) :**
1. Uploader le .apk sur Google Drive
2. Clic droit → "Obtenir le lien"
3. Changer en "Toute personne avec le lien peut voir"
4. Partager ce lien

---

##  PARTIE 2 — WINDOWS (Installateur .EXE)

### Étape 1 — Builder l'app Windows

```bash
cd frontend

# Activer le support Windows (une seule fois)
flutter config --enable-windows-desktop

# Builder
flutter build windows --release

# Fichier produit :
# frontend/build/windows/runner/Release/
```

### Étape 2 — Créer un installateur avec Inno Setup

**Télécharger Inno Setup :** https://jrsoftware.org/isdl.php

Créer le fichier `medibot_installer.iss` :

```iss
[Setup]
AppName=MédiBot Cameroun
AppVersion=1.0.0
AppPublisher=MédiBot Cameroun
AppPublisherURL=https://medibot.cm
DefaultDirName={autopf}\MediBotCameroun
DefaultGroupName=MédiBot Cameroun
OutputBaseFilename=medibot-setup-v1.0
SetupIconFile=assets\icons\icon.ico
Compression=lzma
SolidCompression=yes
WizardStyle=modern
LicenseFile=LICENSE.txt

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "Créer un raccourci sur le Bureau"; Flags: unchecked

[Files]
Source: "build\windows\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\MédiBot Cameroun"; Filename: "{app}\medibot_cameroun.exe"
Name: "{group}\Désinstaller MédiBot"; Filename: "{uninstallexe}"
Name: "{autodesktop}\MédiBot Cameroun"; Filename: "{app}\medibot_cameroun.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\medibot_cameroun.exe"; Description: "Lancer MédiBot Cameroun"; Flags: nowait postinstall skipifsilent
```

**Compiler l'installateur :**
1. Ouvrir Inno Setup
2. Fichier → Ouvrir → sélectionner `medibot_installer.iss`
3. Compiler (F9)
4. Le fichier `medibot-setup-v1.0.exe` est créé

### Étape 3 — Partager l'EXE Windows

**Par Email :**
```
Objet: MédiBot Cameroun - Application Windows

Bonjour,

Veuillez trouver en pièce jointe l'installateur MédiBot Cameroun pour Windows.

 Instructions d'installation :
1. Téléchargez medibot-setup-v1.0.exe
2. Double-cliquez pour lancer l'installation
3. Suivez les instructions de l'assistant
4. MédiBot sera accessible depuis votre Bureau

 Note de sécurité : Windows SmartScreen peut afficher un avertissement
"Application non reconnue". Cliquez "Informations complémentaires" 
puis "Exécuter quand même" - l'application est sécurisée.

 Cette application est uniquement informative.
```

---

##  PARTIE 3 — WEB (Lien URL)

La version web est la plus simple à distribuer : **un seul lien à partager**.

### Option A — Hébergement gratuit sur Netlify (Recommandé)

**Étape 1 — Builder la version web**
```bash
cd frontend
flutter build web --release --web-renderer html
```

**Étape 2 — Déployer sur Netlify**
1. Aller sur https://netlify.com → Créer un compte gratuit
2. Glisser-déposer le dossier `frontend/build/web` sur Netlify
3. Votre app est en ligne en 1 minute !
4. URL générée : `https://medibot-cameroun.netlify.app`

Ou via CLI :
```bash
npm install -g netlify-cli
cd frontend/build/web
netlify deploy --prod --dir .
```

### Option B — Hébergement sur Firebase Hosting (Google)

```bash
# Installer Firebase CLI
npm install -g firebase-tools

# Se connecter
firebase login

# Initialiser dans frontend/
firebase init hosting
# Public directory: build/web
# Single-page app: Yes

# Builder et déployer
flutter build web --release
firebase deploy

# URL : https://medibot-cameroun.web.app
```

### Option C — Hébergement sur votre propre serveur (VPS)

```bash
# Builder
flutter build web --release

# Copier sur le serveur (exemple avec nginx)
scp -r build/web/* user@votre-serveur:/var/www/medibot/

# Configuration nginx
sudo nano /etc/nginx/sites-available/medibot
```

```nginx
server {
    listen 80;
    server_name medibot.votredomaine.cm;
    root /var/www/medibot;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    # Activer HTTPS (Let's Encrypt)
    # certbot --nginx -d medibot.votredomaine.cm
}
```

### Partager le lien web

```
 MédiBot Cameroun est maintenant disponible en ligne !

 Accédez à l'application : https://medibot-cameroun.netlify.app

Compatible avec :
 Smartphones Android
 iPhone / iPad  
 Ordinateurs Windows, Mac, Linux
 Tous les navigateurs modernes

Pas besoin d'installation !
Ajoutez le lien à votre écran d'accueil pour une expérience app native.

 Cette application est uniquement informative et ne remplace pas l'avis d'un médecin.
```

---

##  PARTIE 4 — BACKEND EN PRODUCTION

Pour que l'app fonctionne avec la vraie base de données (pas le mode démo), vous devez héberger le backend.

### Option A — VPS Ubuntu (DigitalOcean, OVH, Hostinger)

**Coût :** ~5-10$/mois

```bash
# Sur le serveur
sudo apt update && sudo apt install docker.io docker-compose-plugin git -y

# Cloner et démarrer
git clone https://votre-repo/medibot.git
cd medibot
docker compose up -d

# L'API est accessible sur : http://VOTRE_IP:8000
```

**Configurer un domaine :**
1. Acheter un domaine (ex: medibot.cm) sur Afriregister ou GoDaddy
2. Pointer le DNS vers l'IP de votre serveur
3. Installer SSL avec Let's Encrypt :
```bash
sudo apt install certbot nginx-certbot
certbot --nginx -d api.medibot.cm
```

### Option B — Railway.app (Gratuit au départ)

1. Créer un compte sur https://railway.app
2. New Project → Deploy from GitHub
3. Sélectionner le dossier backend
4. Railway détecte automatiquement le Dockerfile
5. Ajouter les variables d'environnement (.env)
6. URL générée automatiquement : `https://medibot-production.up.railway.app`

### Option C — Render.com (Gratuit)

1. Créer un compte sur https://render.com
2. New → Web Service → connecter GitHub
3. Root Directory : `backend`
4. Build Command : `pip install -r requirements.txt`
5. Start Command : `uvicorn app.main:app --host 0.0.0.0 --port $PORT`

---

##  MODÈLES D'EMAILS DE DISTRIBUTION

### Email pour testeurs/beta

```
Objet: [BETA] MédiBot Cameroun — Votre invitation

Bonjour [Prénom],

Vous êtes sélectionné(e) pour tester MédiBot Cameroun en avant-première !

MédiBot est un assistant médical intelligent qui analyse vos symptômes
et vous oriente vers les soins adaptés, en français et 6 autres langues
camerounaises.

 Téléchargez l'application :
• Android : [LIEN_APK]
• Windows : [LIEN_EXE]  
• Web :     https://medibot.netlify.app

 Compte de test :
• Email : test@medibot.cm
• Mot de passe : Test1234

 Ce que nous souhaitons tester :
1. Sélection de langue au démarrage
2. Analyse des symptômes
3. Précision des résultats
4. Facilité d'utilisation

 Pour signaler un problème : bugs@medibot.cm

 IMPORTANT : Cette app est informative uniquement.
   Elle ne remplace pas la consultation d'un médecin.

Merci pour votre participation !
L'équipe MédiBot Cameroun
```

### Email pour professionnels de santé

```
Objet: MédiBot Cameroun — Outil d'orientation patient

Bonjour Docteur [Nom],

Nous vous présentons MédiBot Cameroun, un outil numérique d'orientation
médicale conçu pour aider les populations camerounaises à identifier
les maladies prioritaires avant la consultation.

 Fonctionnalités clés :
• Analyse de 30 symptômes en 7 langues (dont Fulfuldé, Ewondo, Haoussa)
• Détection de 17 maladies prioritaires (paludisme, typhoïde, méningite...)
• Évaluation du niveau d'urgence
• Recommandations de traitements de 1ère intention
• Basé sur les protocoles MINSANTE

 Tester l'application :
• Android : [LIEN_APK]
• Web : https://medibot.netlify.app

 MédiBot est un outil d'orientation uniquement. Il ne se substitue
jamais au diagnostic et à la prescription médicale.

Votre retour d'expérience nous est précieux.
Cordialement,
L'équipe MédiBot Cameroun
```

---

##  RÉSUMÉ DES COMMANDES

```bash
# ── Android APK ──────────────────────────────────────────────────────────
cd frontend
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk

# ── Windows ──────────────────────────────────────────────────────────────
cd frontend
flutter build windows --release
# → build/windows/runner/Release/

# ── Web ──────────────────────────────────────────────────────────────────
cd frontend
flutter build web --release
# → build/web/   (à uploader sur Netlify, Firebase, etc.)

# ── Backend Docker ───────────────────────────────────────────────────────
docker compose up -d
# → API sur http://localhost:8000
```

---

##  CHECKLIST AVANT DISTRIBUTION

**Application :**
- [ ] URL API configurée (production ou IP locale)
- [ ] Version de l'app mise à jour dans pubspec.yaml
- [ ] Tests sur différents appareils
- [ ] Disclaimer médical visible dans l'app

**Android :**
- [ ] APK signé avec keystore
- [ ] Testé sur Android 8+ (API 26+)
- [ ] Taille de l'APK acceptable (< 50 MB)

**Windows :**
- [ ] Installateur .exe créé avec Inno Setup
- [ ] Testé sur Windows 10/11
- [ ] Icône de l'app configurée

**Web :**
- [ ] HTTPS activé
- [ ] Testé sur Chrome, Firefox, Safari
- [ ] Compatible mobile (responsive)

**Backend :**
- [ ] Base de données avec les 17 maladies chargées
- [ ] HTTPS sur l'API (pas HTTP en production)
- [ ] Sauvegardes de la BD configurées
