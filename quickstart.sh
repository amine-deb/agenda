#!/bin/bash
# Quick Start Script for Agenda Calendar App
# Usage: ./quickstart.sh

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════╗"
echo "║     Agenda - Smart Calendar Setup            ║"
echo "╚══════════════════════════════════════════════╝"
echo -e "${NC}\n"

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

if ! command -v docker &> /dev/null; then
  echo -e "${RED}❌ Docker is not installed. Visit https://www.docker.com/products/docker-desktop${NC}"
  exit 1
fi

if ! command -v docker-compose &> /dev/null; then
  echo -e "${RED}❌ Docker Compose is not installed. Visit https://docs.docker.com/compose/install/${NC}"
  exit 1
fi

DOCKER_VERSION=$(docker --version | awk '{print $3}' | cut -d',' -f1)
DOCKER_COMPOSE_VERSION=$(docker-compose --version | awk '{print $3}' | cut -d',' -f1)

echo -e "${GREEN}✅ Docker ${DOCKER_VERSION}${NC}"
echo -e "${GREEN}✅ Docker Compose ${DOCKER_COMPOSE_VERSION}${NC}"

# Create .env file if it doesn't exist
echo -e "\n${YELLOW}Setting up environment...${NC}"

if [ ! -f .env ]; then
  echo "📝 Creating .env file..."
  cp .env.example .env
  
  # Generate secure JWT secret
  JWT_SECRET=$(openssl rand -hex 32)
  sed -i.bak "s/JWT_SECRET=.*/JWT_SECRET=${JWT_SECRET}/" .env && rm -f .env.bak
  
  echo -e "${GREEN}✅ .env file created with secure JWT_SECRET${NC}"
  echo -e "${YELLOW}   Note: Update POSTGRES_PASSWORD and other secrets as needed${NC}"
else
  echo -e "${GREEN}✅ .env file already exists${NC}"
fi

# Build images
echo -e "\n${YELLOW}Building Docker images...${NC}"
echo "(This may take 2-3 minutes on first run)"

docker-compose build

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✅ Images built successfully${NC}"
else
  echo -e "${RED}❌ Failed to build images${NC}"
  exit 1
fi

# Start containers
echo -e "\n${YELLOW}Starting services...${NC}"

docker-compose up -d

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✅ Services started${NC}"
else
  echo -e "${RED}❌ Failed to start services${NC}"
  exit 1
fi

# Wait for services to be healthy
echo -e "\n${YELLOW}Waiting for services to be healthy...${NC}"
sleep 10

# Check health
MAX_ATTEMPTS=30
ATTEMPT=0

while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
  if curl -s http://localhost:8080/health > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Backend is healthy${NC}"
    break
  fi
  ATTEMPT=$((ATTEMPT + 1))
  echo -n "."
  sleep 1
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
  echo -e "\n${RED}❌ Backend health check failed. Check logs with: docker-compose logs backend${NC}"
  exit 1
fi

# Display info
echo -e "\n${BLUE}════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✨ Setup Complete!${NC}"
echo -e "${BLUE}════════════════════════════════════════════════${NC}\n"

echo -e "📍 ${YELLOW}Access the application:${NC}"
echo -e "   🌐 Frontend: ${BLUE}http://localhost${NC}"
echo -e "   📡 API: ${BLUE}http://localhost/api/v1${NC}"
echo -e "   🗄️  Database: ${BLUE}localhost:5432${NC}"
echo -e "   💾 Cache: ${BLUE}localhost:11211${NC}\n"

echo -e "📋 ${YELLOW}Next steps:${NC}"
echo -e "   1. Open http://localhost in your browser"
echo -e "   2. Click 'Create Account' to register"
echo -e "   3. Start creating events!\n"

echo -e "🛠️  ${YELLOW}Useful commands:${NC}"
echo -e "   ${BLUE}make logs${NC}              - View container logs"
echo -e "   ${BLUE}make ps${NC}                - Show running containers"
echo -e "   ${BLUE}make db-shell${NC}          - Access PostgreSQL"
echo -e "   ${BLUE}make down${NC}              - Stop all services"
echo -e "   ${BLUE}make help${NC}              - Show all commands\n"

echo -e "📚 ${YELLOW}Documentation:${NC}"
echo -e "   ${BLUE}README.md${NC}              - Full project documentation"
echo -e "   ${BLUE}DEPLOYMENT.md${NC}          - Production deployment guide"
echo -e "   ${BLUE}Makefile${NC}               - Development commands\n"

echo -e "❓ ${YELLOW}Issues?${NC}"
echo -e "   Run ${BLUE}docker-compose logs${NC} to see detailed logs"
echo -e "   Check ${BLUE}DEPLOYMENT.md${NC} troubleshooting section\n"

echo -e "${GREEN}Happy organizing! 🎉${NC}\n"
