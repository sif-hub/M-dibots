#  MédiBot Cameroun — Guide de Lancement Complet

---

##  Démarrage Rapide (1 minute)

### Linux / Mac
```bash
cd medibot
chmod +x start.sh
./start.sh
```

### Windows
```powershell
cd medibot
.\start.ps1
```

---

##  PRÉREQUIS À INSTALLER

### 1. Docker Desktop
| OS | Lien |
|----|------|
| Windows | https://desktop.docker.com/win/stable/Docker%20Desktop%20Installer.exe |
| Mac | https://desktop.docker.com/mac/stable/amd64/Docker.dmg |
| Ubuntu | `sudo apt install docker.io docker-compose-plugin` |

**Après installation :** Lancez Docker Desktop et attendez qu'il soit prêt (icône de baleine dans la barre des tâches).

### 2. Flutter SDK
1. Aller sur https://flutter.dev/docs/get-started/install
2. Choisir votre OS
3. Suivre les instructions
4. Vérifier : `flutter doctor`

---

##  PARTIE 1 — BACKEND (Docker)

### Étape 1 : Ouvrir un terminal dans le dossier medibot
```
medibot/          ← Ouvrir le terminal ici
├── backend/
├── frontend/
├── docker-compose.yml
└── start.sh
```

**VSCode :** Clic droit sur le dossier medibot → "Ouvrir dans le terminal intégré"  
**Windows :** Shift + clic droit → "Ouvrir une fenêtre PowerShell ici"  
**Mac :** Clic droit → "Nouveau terminal au dossier"  

### Étape 2 : Lancer Docker Compose
```bash
docker-compose up -d
```

> Si erreur "docker-compose not found", essayez : `docker compose up -d` (sans tiret)

### Étape 3 : Attendre ~30 secondes puis vérifier
```bash
# Vérifier que tout tourne
docker-compose ps

# Résultat attendu :
# medibot_db       Up      5432/tcp
# medibot_backend  Up      0.0.0.0:8000->8000/tcp
# medibot_pgadmin  Up      0.0.0.0:5050->80/tcp
```

### Étape 4 : Tester l'API
Ouvrir dans un navigateur : http://localhost:8000/docs

Vous devriez voir la **documentation Swagger interactive** de l'API.

---

##  PARTIE 2 — FRONTEND (Flutter)

### Étape 1 : Ouvrir un DEUXIÈME terminal dans le dossier frontend
```bash
cd medibot/frontend
```

### Étape 2 : Installer les dépendances
```bash
flutter pub get
```

### Étape 3 : Lancer l'application

#### Option A — Sur Chrome (recommandé pour débuter)
```bash
flutter run -d chrome
```

#### Option B — Sur Android
```bash
# Activer le mode développeur sur votre téléphone :
# Paramètres → À propos → Appuyer 7 fois sur "Numéro de build"
# Paramètres → Options développeur → Débogage USB → Activer

# Brancher le téléphone en USB, puis :
flutter devices        # Voir les appareils disponibles
flutter run            # Lance sur le premier appareil trouvé
```

#### Option C — Sur Émulateur Android (Android Studio requis)
```bash
# Lancer Android Studio → Device Manager → Créer un émulateur → Lancer
flutter run -d emulator-5554
```

#### Option D — Sur iOS (Mac uniquement)
```bash
# Ouvrir Simulateur.app depuis Spotlight, puis :
flutter run -d ios
```

---

##  ACCÈS AUX SERVICES

| Service | URL | Description |
|---------|-----|-------------|
|  App Flutter | Chrome ou téléphone | Interface patient |
|  API REST | http://localhost:8000 | Backend FastAPI |
|  API Docs | http://localhost:8000/docs | Swagger interactif |
|  PgAdmin | http://localhost:5050 | Gestion base de données |
|  Health Check | http://localhost:8000/health | Santé de l'API |

**PgAdmin :**
- Email : `admin@medibot.cm`
- Mot de passe : `admin123`
- Serveur BD : hôte `db`, port `5432`, user `medibot`, pass `medibot_pass`

---

##  CONFIGURATION DE L'URL API (Important)

Par défaut, Flutter se connecte à `http://localhost:8000`.

Si vous testez sur **téléphone Android réel** (pas émulateur) :
```dart
// Modifier dans frontend/lib/services/api_service.dart
// Remplacer :
const String kBaseUrl = 'http://localhost:8000/api/v1';
// Par l'IP de votre ordinateur :
const String kBaseUrl = 'http://192.168.1.X:8000/api/v1';
//                               ↑ Votre IP locale
```

**Trouver votre IP locale :**
- Windows : `ipconfig` → chercher "Adresse IPv4"
- Mac/Linux : `ifconfig` → chercher `inet 192.168.x.x`

---

##  TESTER L'APPLICATION

### 1. Créer un compte
- Ouvrir l'app → S'inscrire
- Remplir le formulaire (email + mot de passe)

### 2. Choisir sa langue
- Au premier lancement → sélectionner la langue
- Ou depuis Profil → Changer de langue

### 3. Faire une analyse
- Accueil → Bouton vert "Nouvelle Analyse"
- Sélectionner les symptômes (ex: Fièvre + Frissons + Fatigue)
- Ajuster température et durée
- Appuyer sur "Analyser"

### 4. Voir les résultats
- Maladies probables avec probabilités
- Niveau de gravité + recommandations
- Conseils préliminaires + traitements

### 5. Tester l'API directement
Aller sur http://localhost:8000/docs et tester les endpoints :

```
POST /api/v1/auth/register   → Créer un compte
POST /api/v1/auth/login      → Se connecter
POST /api/v1/analysis        → Analyser des symptômes
GET  /api/v1/analysis/symptoms/list  → Liste des symptômes
```

---

##  RÉSOLUTION DES PROBLÈMES COURANTS

###  "docker: command not found"
→ Docker n'est pas installé. Télécharger sur https://www.docker.com

###  "Cannot connect to Docker daemon"
→ Docker Desktop n'est pas démarré. Ouvrir Docker Desktop et attendre l'icône verte.

###  Port 8000 déjà utilisé
```bash
# Trouver le processus qui utilise le port
lsof -i :8000         # Mac/Linux
netstat -ano | findstr :8000  # Windows

# Changer le port dans docker-compose.yml :
# "8000:8000" → "8001:8000"
# Puis modifier kBaseUrl dans api_service.dart
```

###  Port 5432 déjà utilisé (PostgreSQL local)
```bash
# Changer dans docker-compose.yml :
# "5432:5432" → "5433:5432"
```

###  "flutter: command not found"
→ Flutter n'est pas installé ou pas dans le PATH.
```bash
# Vérifier :
flutter doctor

# Si non trouvé, ajouter au PATH :
export PATH="$PATH:/chemin/vers/flutter/bin"
```

###  "No connected devices"
```bash
flutter devices        # Lister les appareils
flutter run -d chrome  # Forcer Chrome
```

###  L'app Flutter ne se connecte pas à l'API
```bash
# Vérifier que le backend tourne :
curl http://localhost:8000/health

# Vérifier l'URL dans api_service.dart :
# const String kBaseUrl = 'http://localhost:8000/api/v1';
```

###  La base de données est vide (pas de maladies)
```bash
# Réinitialiser la BD (supprime toutes les données) :
docker-compose down -v
docker-compose up -d
# Attendre 30 secondes — le script init.sql se relance automatiquement
```

###  Erreur "image not found" au build Docker
```bash
# Forcer le rebuild :
docker-compose build --no-cache
docker-compose up -d
```

---

##  COMMANDES UTILES

```bash
# ── Backend ──────────────────────────────────────────────────

# Démarrer
docker-compose up -d

# Arrêter
docker-compose down

# Voir les logs en temps réel
docker-compose logs -f backend

# Voir les logs de la BD
docker-compose logs -f db

# Redémarrer un service
docker-compose restart backend

# Accéder à la BD directement
docker-compose exec db psql -U medibot -d medibot_db

# Réinitialiser complètement ( supprime les données)
docker-compose down -v && docker-compose up -d

# ── Flutter ──────────────────────────────────────────────────

# Installer les dépendances
flutter pub get

# Lancer sur Chrome
flutter run -d chrome

# Hot reload (dans le terminal Flutter)
# Appuyer sur 'r'

# Hot restart
# Appuyer sur 'R'

# Voir les appareils
flutter devices

# Builder pour la production web
flutter build web --release

# Builder APK Android
flutter build apk --release

# Nettoyer le cache
flutter clean && flutter pub get

# ── Diagnostic ───────────────────────────────────────────────

# Vérifier l'état général
docker-compose ps

# Tester l'API
curl http://localhost:8000/health

# Vérifier Flutter
flutter doctor -v
```

---

##  STRUCTURE DU PROJET

```
medibot/
├──  docker-compose.yml      ← Orchestration des services
├──  .env                    ← Variables d'environnement
├──  start.sh                ← Script Linux/Mac
├──  start.ps1               ← Script Windows
├──  README.md               ← Documentation générale
├──  LANCEMENT.md            ← Ce fichier
│
├── backend/
│   ├──  Dockerfile
│   ├──  requirements.txt    ← Dépendances Python
│   ├── database/
│   │   └──  init.sql        ← Schéma BD + 17 maladies + 30 symptômes
│   └── app/
│       ├──   main.py         ← Point d'entrée FastAPI
│       ├── core/
│       │   ├── config.py      ← Configuration
│       │   ├── database.py    ← Connexion BD
│       │   └── security.py    ← JWT + bcrypt
│       ├── models/
│       │   └── models.py      ← Modèles SQLAlchemy (21 tables)
│       ├── schemas/
│       │   └── schemas.py     ← Validation Pydantic
│       ├── services/
│       │   └── ai_engine.py   ←  Moteur IA médical
│       └── api/routes/
│           ├── auth.py        ← Register/Login/Me
│           ├── patients.py    ← Profil/Antécédents/Médicaments
│           ├── analysis.py    ← Analyse IA + Historique
│           └── admin.py       ← Administration
│
└── frontend/
    ├──  pubspec.yaml        ← Dépendances Flutter
    └── lib/
        ├──  main.dart       ← Point d'entrée + Thème
        ├── config/
        │   ├── translations.dart  ←  1200+ traductions (7 langues)
        │   └── lang_provider.dart ← Provider de langue
        ├── services/
        │   └── api_service.dart   ← Client HTTP (+ mode démo)
        ├── widgets/
        │   └── language_selector.dart ← Sélecteur de langue
        └── screens/
            ├── splash_screen.dart  ← Démarrage + choix de langue
            ├── login_screen.dart   ← Connexion
            ├── register_screen.dart← Inscription 2 étapes
            ├── home_screen.dart    ← Dashboard
            ├── symptom_screen.dart ← Saisie symptômes (30 symptômes, 7 langues)
            ├── result_screen.dart  ← Résultats IA
            ├── history_screen.dart ← Historique
            └── profile_screen.dart ← Profil + sélecteur langue
```

---

##  Comment fonctionne l'IA Médicale

1. Patient sélectionne ses symptômes (dans sa langue)
2. Appui sur "Analyser"
3. **Si backend disponible** → Envoi à l'API → Moteur IA Python → Résultats
4. **Si backend indisponible** → Moteur IA Flutter embarqué → Mode démo

Le moteur analyse en 5 étapes :
1. Score brut (symptôme × poids × fréquence)
2. Facteurs de risque patient (âge, antécédents, grossesse...)
3. Corrections contextuelles (fièvre élevée, durée longue)
4. Ranking des maladies (Top 5)
5. Évaluation gravité (Low/Moderate/High/Critical)

---

##  Disclaimer

**Cette application est uniquement informative et ne remplace pas l'avis d'un professionnel de santé.**

---

**Version** : 1.0.0  
**Stack** : FastAPI + PostgreSQL + Flutter + Docker  
**Langues** : Français, English, Fulfuldé, Ewondo, Bulu, Bassa, Haoussa
