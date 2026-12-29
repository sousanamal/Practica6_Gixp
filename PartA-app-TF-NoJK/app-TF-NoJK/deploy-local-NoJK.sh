#!/bin/bash

set -e

echo "🚀 Iniciant desplegament local amb terraform (v2.1)..."

# Colors per a output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Funció per mostrar missatges
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Verificar prerequisits
check_prerequisites() {
    log_info "Verificant prerequisits..."
    
    # Verificar Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker no està instal·lat"
        exit 1
    fi
    
    # Verificar Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose no està instal·lat"
        exit 1
    fi
    
    # Verificar que els contenidors estan en marxa
    if ! docker-compose ps | grep -q "Up"; then
        log_warn "Els contenidors no estan en marxa. Iniciant..."
        docker-compose up -d
        sleep 10
    fi
    
    log_info "Prerequisits verificats correctament"
}

# Versió de l'aplicació
VERSION="v2-$(date +%Y%m%d-%H%M%S)"
REGISTRY="localhost:5000"

log_info "Versió: ${VERSION}"
log_info "Registry: ${REGISTRY}"

# Verificar prerequisits
check_prerequisites

# 1. Construir aplicació
log_info "📦 Construint aplicació..."
cd app

# Verificar que existeix Dockerfile
if [ ! -f "Dockerfile" ]; then
    log_warn "No s'ha trobat Dockerfile, creant un de bàsic..."
    exit    
fi

docker build \
  -t ${REGISTRY}/app:${VERSION} \
  -t ${REGISTRY}/app:latest \
  --build-arg APP_VERSION=${VERSION} \
  .

cd ..

# 2. Pujar al registry local
log_info "⬆️  Pujant imatge al registry local..."
docker push ${REGISTRY}/app:${VERSION}
docker push ${REGISTRY}/app:latest

# 3. Executar Terraform
log_info "🏗️  Executant Terraform..."
cd terraform

# Inicialitzar si no ho està
if [ ! -d ".terraform" ]; then
    terraform init
fi

# Validar i aplicar
terraform validate
terraform plan -var="app_version=${VERSION}" -out=tfplan
terraform apply -auto-approve tfplan

# Mostrar outputs
terraform output

cd ..

log_info "🔍 Verificant desplegament..."
sleep 10

# Provar endpoints
echo ""
echo "🔗 Provant connexió a l'aplicació..."

max_retries=10
retry_count=0

while [ $retry_count -lt $max_retries ]; do
    if curl -s http://localhost:8084/health > /dev/null; then
        log_info "✅ Aplicació accessible"
        break
    else
        log_warn "⏳ Aplicació no accessible, reintent ($((retry_count+1))/$max_retries)..."
        retry_count=$((retry_count+1))
        sleep 5
    fi
done

if [ $retry_count -eq $max_retries ]; then
    log_error "❌ L'aplicació no està accessible després de $max_retries intents"
    exit 1
fi

# Mostrar informació de salut
echo ""
echo "📊 ESTAT DEL SISTEMA:"
echo "====================="
curl -s http://localhost:8084/health | jq -r . || curl -s http://localhost:8084/health

echo ""
echo "📈 MÈTRIQUES:"
curl -s http://localhost:8084/metrics | head -5 || echo "Metrics no disponibles"

echo ""
echo "🌐 URLs DISPONIBLES:"
echo "==================="
echo "Aplicació:        http://localhost:8084"
echo "API Status:       http://localhost:8084/api/status"
echo "Salut:            http://localhost:8084/health"
echo "Prometheus:       http://localhost:9090"
echo "Docker Registry:  http://localhost:5000/v2/_catalog"
echo "Gitea:            http://localhost:3000"

echo ""
echo "📦 INFORMACIÓ DE LA VERSIÓ:"
echo "==========================="
echo "Versió desplegada: ${VERSION}"
echo "Imatge Docker: ${REGISTRY}/app:${VERSION}"
echo "Data/Hora: $(date)"

echo ""
log_info "✅ DESPLEGAMENT amb Terraform COMPLETAT AMB ÈXIT!"
