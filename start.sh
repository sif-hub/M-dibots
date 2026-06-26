#!/bin/bash

# ============================================================
# MédiBot Cameroun — Script de démarrage Linux/Mac
# ============================================================

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║         🏥 MédiBot Cameroun — Démarrage                 ║${NC}"
echo -e "${BLUE}║         Assistant Médical Intelligent Multilingue        ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""

# ── VÉRIFICATIONS ────────────────────────────────────────────────────────────

echo -e "${CYAN}📋 Vérification des prérequis...${NC}"

check_command() {
    if command -v "$1" &>/dev/null; then
        echo -e "  ${GREEN}✓${NC} $1 installé ($(command -v $1))"
        return 0
    else
        echo -e "  ${RED}✗${NC} $1 NON installé"
        return 1
    fi
}

DOCKER_OK=true
FLUTTER_OK=true

check_command docker   || DOCKER_OK=false
check_command docker-compose || {
    # Docker compose v2
    docker compose version &>/dev/null && echo -e "  ${GREEN}✓${NC} docker compose (v2) installé" || DOCKER_OK=false
}
check_command flutter  || FLUTTER_OK=false

echo ""

if [ "$DOCKER_OK" = false ]; then
    echo -e "${RED}❌ Docker n'est pas installé.${NC}"
    echo "   Téléchargez Docker Desktop: https://www.docker.com/products/docker-desktop"
    echo ""
fi

# ── MODE CHOIX ───────────────────────────────────────────────────────────────

echo -e "${CYAN}Que voulez-vous démarrer ?${NC}"
echo ""
echo "  1) Backend seulement (Docker: BD + API FastAPI)"
echo "  2) Frontend seulement (Flutter)"
echo "  3) Tout lancer (Backend Docker + Flutter)"
echo "  4) Quitter"
echo ""
read -p "Votre choix [1-4]: " choice
echo ""

# ── FONCTIONS ────────────────────────────────────────────────────────────────

start_backend() {
    echo -e "${CYAN}🐳 Démarrage du Backend (Docker)...${NC}"
    echo ""

    # Vérifier si Docker est lancé
    if ! docker info &>/dev/null; then
        echo -e "${RED}❌ Docker n'est pas démarré. Lancez Docker Desktop d'abord.${NC}"
        exit 1
    fi

    # Copier .env si nécessaire
    if [ ! -f ".env" ]; then
        echo -e "${YELLOW}  → Création du fichier .env${NC}"
        cat > .env << 'EOF'
DATABASE_URL=postgresql://medibot:medibot_pass@db:5432/medibot_db
SECRET_KEY=medibot-secret-key-change-in-production-2024
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=60
DEBUG=True
EOF
    fi

    # Démarrer les containers
    if command -v docker-compose &>/dev/null; then
        docker-compose up -d --build
    else
        docker compose up -d --build
    fi

    echo ""
    echo -e "${YELLOW}⏳ Attente du démarrage de la base de données (20 secondes)...${NC}"
    sleep 20

    # Vérifier le statut
    echo ""
    echo -e "${CYAN}📊 Statut des services:${NC}"
    if command -v docker-compose &>/dev/null; then
        docker-compose ps
    else
        docker compose ps
    fi

    echo ""
    echo -e "${GREEN}✅ Backend démarré avec succès!${NC}"
    echo ""
    echo -e "  📡 ${CYAN}API Backend:${NC}     http://localhost:8000"
    echo -e "  📖 ${CYAN}Documentation:${NC}   http://localhost:8000/docs"
    echo -e "  🗄️  ${CYAN}PgAdmin:${NC}         http://localhost:5050"
    echo ""
    echo -e "  ${YELLOW}PgAdmin login:${NC}"
    echo -e "    Email:    admin@medibot.cm"
    echo -e "    Password: admin123"
    echo ""

    # Test de santé
    echo -e "${CYAN}🔍 Test de santé de l'API...${NC}"
    sleep 5
    if curl -s http://localhost:8000/health | grep -q "ok"; then
        echo -e "${GREEN}  ✅ API opérationnelle!${NC}"
    else
        echo -e "${YELLOW}  ⚠️  L'API démarre encore, attendez 30 secondes et vérifiez http://localhost:8000/health${NC}"
    fi
}

start_flutter() {
    echo -e "${CYAN}📱 Démarrage du Frontend (Flutter)...${NC}"
    echo ""

    if [ ! -d "frontend" ]; then
        echo -e "${RED}❌ Dossier 'frontend' introuvable. Êtes-vous dans le bon répertoire?${NC}"
        exit 1
    fi

    cd frontend

    echo -e "${YELLOW}  → Installation des dépendances Flutter...${NC}"
    flutter pub get

    echo ""
    echo -e "${CYAN}Sur quel appareil lancer l'application ?${NC}"
    echo ""
    echo "  1) Chrome (Web)"
    echo "  2) Android (émulateur ou appareil connecté)"
    echo "  3) iOS (simulateur - Mac uniquement)"
    echo "  4) Lister les appareils disponibles"
    echo ""
    read -p "Votre choix [1-4]: " device_choice
    echo ""

    case $device_choice in
        1)
            echo -e "${GREEN}🌐 Lancement sur Chrome...${NC}"
            echo ""
            echo -e "${YELLOW}Note:${NC} L'app se connecte au backend sur http://localhost:8000"
            echo -e "       Modifiez 'kBaseUrl' dans lib/services/api_service.dart si besoin."
            echo ""
            flutter run -d chrome
            ;;
        2)
            echo -e "${GREEN}🤖 Lancement sur Android...${NC}"
            flutter run -d android
            ;;
        3)
            echo -e "${GREEN}🍎 Lancement sur iOS...${NC}"
            flutter run -d ios
            ;;
        4)
            echo "Appareils disponibles:"
            flutter devices
            echo ""
            read -p "Entrez l'ID de l'appareil: " device_id
            flutter run -d "$device_id"
            ;;
        *)
            echo -e "${RED}Choix invalide.${NC}"
            ;;
    esac

    cd ..
}

# ── EXÉCUTION ────────────────────────────────────────────────────────────────

case $choice in
    1)
        start_backend
        ;;
    2)
        start_flutter
        ;;
    3)
        start_backend
        echo ""
        read -p "Backend démarré. Appuyez sur ENTRÉE pour lancer Flutter..." 
        start_flutter
        ;;
    4)
        echo "Au revoir!"
        exit 0
        ;;
    *)
        echo -e "${RED}Choix invalide.${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  ⚕️  MédiBot Cameroun — Commandes utiles                 ║${NC}"
echo -e "${BLUE}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${BLUE}║  Arrêter:     docker-compose down                        ║${NC}"
echo -e "${BLUE}║  Logs:        docker-compose logs -f backend             ║${NC}"
echo -e "${BLUE}║  Reset BD:    docker-compose down -v && docker-compose up║${NC}"
echo -e "${BLUE}║  Hot reload:  appuyez 'r' dans le terminal Flutter       ║${NC}"
echo -e "${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
