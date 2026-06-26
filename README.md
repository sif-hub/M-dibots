#  MédiBot Cameroun

Assistant médical intelligent multilingue pour le Cameroun.

##  Démarrage en 3 commandes

```bash
# 1. Copier la config
cp .env.example .env   # ou utilisez le .env déjà inclus

# 2. Démarrer tout (BD + Backend + PgAdmin)
docker-compose up -d

# 3. Lancer le frontend Flutter
cd frontend && flutter pub get && flutter run
```

##  Accès

| Service        | URL                          |
|----------------|------------------------------|
| API Backend    | http://localhost:8000        |
| Documentation  | http://localhost:8000/docs   |
| PgAdmin        | http://localhost:5050        |
| Frontend Web   | `flutter run -d chrome`      |

**PgAdmin** → Email: `admin@medibot.cm` / Pass: `admin123`

##  Structure

```
medibot/
├── backend/
│   ├── app/
│   │   ├── api/routes/     ← auth, patients, analysis, admin
│   │   ├── core/           ← config, database, security
│   │   ├── models/         ← SQLAlchemy (User, Patient, Disease, Analysis...)
│   │   ├── schemas/        ← Pydantic (validation)
│   │   ├── services/       ← ai_engine.py (moteur IA)
│   │   └── main.py
│   ├── database/
│   │   └── init.sql        ← Schéma + 17 maladies + 30 symptômes + mappings IA
│   ├── Dockerfile
│   └── requirements.txt
├── frontend/
│   ├── lib/
│   │   ├── screens/        ← splash, login, register, home, symptom, result, history, profile
│   │   ├── services/       ← api_service.dart
│   │   └── main.dart
│   └── pubspec.yaml
├── docker-compose.yml
├── .env
└── README.md
```

##  Moteur IA Médical

Le moteur analyse les symptômes via un algorithme probabiliste en 5 étapes:

1. **Scores bruts** — Poids × Fréquence pour chaque symptôme/maladie
2. **Facteurs de risque** — Âge, grossesse, VIH, drépanocytose, diabète
3. **Corrections contextuelles** — Température, durée des symptômes
4. **Ranking** — Top 5 maladies filtrées par seuil de confiance
5. **Gravité** — Low / Moderate / High / Critical + niveau d'urgence

##  Maladies couvertes (17)

Paludisme, Typhoïde, Choléra, Tuberculose, Pneumonie, Asthme, COVID-19,
Dengue, Hépatite B, Infection urinaire, Gastro-entérite, Malnutrition,
Hypertension, Diabète, Drépanocytose, Méningite, IRA

##  API — Endpoints principaux

```
POST /api/v1/auth/register      Créer un compte
POST /api/v1/auth/login         Se connecter
GET  /api/v1/patients/profile   Profil patient
POST /api/v1/analysis           ← Lancer une analyse IA
GET  /api/v1/analysis/history   Historique
GET  /api/v1/analysis/symptoms/list  Liste des symptômes
```

##  Disclaimer

Cette application est **uniquement informative** et ne remplace pas
l'avis d'un professionnel de santé.
