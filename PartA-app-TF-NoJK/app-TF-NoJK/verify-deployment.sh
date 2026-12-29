#!/bin/bash

echo "🔍 VERIFICANT DESPLEGAMENT LOCAL V2"
echo "==================================="

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

check_service() {
    local name=$1
    local url=$2
    local expected_code=${3:-200}
    
    echo -n "Verificant $name ($url)... "
    
    if curl -s -o /dev/null -w "%{http_code}" "$url" | grep -q -E "($expected_code||302)"; then
        echo -e "${GREEN}OK${NC}"
        return 0
    else
        echo -e "${RED}FALLIT${NC}"
        return 1
    fi
}

echo ""
echo "📦 SERVEIS DOCKER:"
echo "-----------------"
docker-compose ps --services | while read service; do
    status=$(docker-compose ps $service | tail -1 | awk '{print $4}')
    echo "  $service: $status"
done

echo ""
echo "🌐 PROVANT CONNEXIONS:"
echo "---------------------"

# Llista de serveis a verificar
services=(
#    "Jenkins:http://localhost:8080"
    "Gitea:http://localhost:3000"
    "Docker Registry:http://localhost:5000/v2/_catalog"
#    "Artifactory UI:http://localhost:8081"
#    "Artifactory API:http://localhost:8082/artifactory/api/system/ping"
    "Aplicació:http://localhost:8084/health"
    "Prometheus:http://localhost:9090"
#    "MinIO Console:http://localhost:9001"
)

all_ok=true

for service_info in "${services[@]}"; do
    IFS=':' read -r name url <<< "$service_info"
    if ! check_service "$name" "$url"; then
        all_ok=false
    fi
done

echo ""
echo "🐳 IMATGES DOCKER:"
echo "-----------------"
docker images | grep -E "(localhost:5000|app)" | head -10

echo ""
echo "📊 INFORMACIÓ DE L'APLICACIÓ:"
echo "----------------------------"
curl -s http://localhost:8084/ | jq -r '.message, "Versió: " + .version, "Entorn: " + .environment' 2>/dev/null || \
curl -s http://localhost:8084/

echo ""
echo "🗄️  ESTAT DE LA BASE DE DADES:"
echo "------------------------------"
curl -s http://localhost:8084/api/health/db 2>/dev/null | jq -r '.status, .database + " " + .version' || \
echo "Base de dades no accessible"

echo ""
if $all_ok; then
    echo -e "${GREEN}✅ TOTS ELS SERVEIS ESTAN OPERACIONALS${NC}"
    echo ""
    echo "🎉 DESPLEGAMENT COMPROVAT CORRECTAMENT!"
else
    echo -e "${RED}⚠️  ALGUNS SERVEIS PODRIEN TENIR PROBLEMES${NC}"
    echo ""
    echo "💡 Consells de diagnòstic:"
    echo "  1. Verificar logs: docker-compose logs"
    echo "  2. Reiniciar serveis: docker-compose restart"
    echo "  3. Verificar xarxa: docker network ls"
    exit 1
fi

echo ""
echo "📋 RESUM D'URLS:"
echo "--------------"
#echo "Jenkins:         http://localhost:8080"
echo "Gitea:           http://localhost:3000"
echo "Aplicació:       http://localhost:8084"
echo "Salut:           http://localhost:8084/health"
echo "Docker Registry: http://localhost:5000/v2/_catalog"
#echo "Artifactory:     http://localhost:8081"
echo "Prometheus:      http://localhost:9090"
#echo "MinIO:           http://localhost:9001"
