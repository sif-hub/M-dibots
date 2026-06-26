# ============================================================
# MédiBot Cameroun — Script de démarrage Windows (PowerShell)
# ============================================================

$Host.UI.RawUI.WindowTitle = "MédiBot Cameroun - Démarrage"

function Write-Color($text, $color = "White") {
    Write-Host $text -ForegroundColor $color
}

Write-Color ""
Write-Color "╔══════════════════════════════════════════════════════════╗" Cyan
Write-Color "║         🏥 MédiBot Cameroun — Démarrage Windows         ║" Cyan
Write-Color "║         Assistant Médical Intelligent Multilingue        ║" Cyan
Write-Color "╚══════════════════════════════════════════════════════════╝" Cyan
Write-Color ""

# ── VÉRIFICATIONS ────────────────────────────────────────────────────────────

Write-Color "📋 Vérification des prérequis..." Yellow

function Check-Command($cmd) {
    $exists = Get-Command $cmd -ErrorAction SilentlyContinue
    if ($exists) {
        Write-Color "  ✓ $cmd installé" Green
        return $true
    } else {
        Write-Color "  ✗ $cmd NON installé" Red
        return $false
    }
}

$dockerOK  = Check-Command "docker"
$flutterOK = Check-Command "flutter"

Write-Color ""

if (-not $dockerOK) {
    Write-Color "❌ Docker n'est pas installé." Red
    Write-Color "   Téléchargez Docker Desktop: https://www.docker.com/products/docker-desktop" Yellow
    Write-Color ""
}

# ── MENU ─────────────────────────────────────────────────────────────────────

Write-Color "Que voulez-vous démarrer ?" Cyan
Write-Color ""
Write-Color "  1) Backend seulement (Docker: BD + API FastAPI)"
Write-Color "  2) Frontend seulement (Flutter)"
Write-Color "  3) Tout lancer (Backend + Flutter)"
Write-Color "  4) Quitter"
Write-Color ""
$choice = Read-Host "Votre choix [1-4]"
Write-Color ""

# ── FONCTIONS ────────────────────────────────────────────────────────────────

function Start-Backend {
    Write-Color "🐳 Démarrage du Backend (Docker)..." Cyan
    Write-Color ""

    # Vérifier si Docker tourne
    $dockerRunning = docker info 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Color "❌ Docker n'est pas démarré. Lancez Docker Desktop d'abord." Red
        exit 1
    }

    # Créer .env si nécessaire
    if (-not (Test-Path ".env")) {
        Write-Color "  → Création du fichier .env" Yellow
        @"
DATABASE_URL=postgresql://medibot:medibot_pass@db:5432/medibot_db
SECRET_KEY=medibot-secret-key-change-in-production-2024
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
DEBUG=True
"@ | Set-Content ".env"
    }

    # Démarrer Docker Compose
    Write-Color "  → Démarrage des containers Docker..." Yellow
    docker compose up -d --build

    Write-Color ""
    Write-Color "⏳ Attente du démarrage (25 secondes)..." Yellow
    Start-Sleep -Seconds 25

    # Statut
    Write-Color ""
    Write-Color "📊 Statut des services:" Cyan
    docker compose ps

    Write-Color ""
    Write-Color "✅ Backend démarré!" Green
    Write-Color ""
    Write-Color "  📡 API Backend:    http://localhost:8000" Cyan
    Write-Color "  📖 Documentation:  http://localhost:8000/docs" Cyan
    Write-Color "  🗄️  PgAdmin:        http://localhost:5050" Cyan
    Write-Color ""
    Write-Color "  PgAdmin login:" Yellow
    Write-Color "    Email:    admin@medibot.cm"
    Write-Color "    Password: admin123"
    Write-Color ""

    # Test
    Start-Sleep -Seconds 5
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8000/health" -TimeoutSec 5
        if ($response.StatusCode -eq 200) {
            Write-Color "  ✅ API opérationnelle!" Green
        }
    } catch {
        Write-Color "  ⚠️  L'API démarre encore. Vérifiez http://localhost:8000/health dans 30s" Yellow
    }
}

function Start-Flutter {
    Write-Color "📱 Démarrage du Frontend (Flutter)..." Cyan
    Write-Color ""

    if (-not (Test-Path "frontend")) {
        Write-Color "❌ Dossier 'frontend' introuvable." Red
        exit 1
    }

    Set-Location frontend

    Write-Color "  → Installation des dépendances..." Yellow
    flutter pub get

    Write-Color ""
    Write-Color "Sur quel appareil lancer l'application ?" Cyan
    Write-Color ""
    Write-Color "  1) Chrome (Web)"
    Write-Color "  2) Android"
    Write-Color "  3) Lister les appareils"
    Write-Color ""
    $deviceChoice = Read-Host "Votre choix [1-3]"
    Write-Color ""

    switch ($deviceChoice) {
        "1" {
            Write-Color "🌐 Lancement sur Chrome..." Green
            Write-Color ""
            Write-Color "Note: L'app se connecte au backend sur http://localhost:8000" Yellow
            Write-Color "      Modifiez 'kBaseUrl' dans lib/services/api_service.dart si besoin." Yellow
            Write-Color ""
            flutter run -d chrome
        }
        "2" {
            Write-Color "🤖 Lancement sur Android..." Green
            flutter run -d android
        }
        "3" {
            flutter devices
            Write-Color ""
            $deviceId = Read-Host "Entrez l'ID de l'appareil"
            flutter run -d $deviceId
        }
    }

    Set-Location ..
}

# ── EXÉCUTION ────────────────────────────────────────────────────────────────

switch ($choice) {
    "1" { Start-Backend }
    "2" { Start-Flutter }
    "3" {
        Start-Backend
        Write-Color ""
        Read-Host "Backend démarré. Appuyez sur ENTRÉE pour lancer Flutter"
        Start-Flutter
    }
    "4" { Write-Color "Au revoir!"; exit 0 }
    default { Write-Color "Choix invalide." Red; exit 1 }
}

Write-Color ""
Write-Color "╔══════════════════════════════════════════════════════════╗" Cyan
Write-Color "║  ⚕️  MédiBot — Commandes utiles                          ║" Cyan
Write-Color "╠══════════════════════════════════════════════════════════╣" Cyan
Write-Color "║  Arrêter:   docker compose down                          ║" Cyan
Write-Color "║  Logs:      docker compose logs -f backend               ║" Cyan
Write-Color "║  Reset BD:  docker compose down -v && docker compose up  ║" Cyan
Write-Color "╚══════════════════════════════════════════════════════════╝" Cyan
Write-Color ""
