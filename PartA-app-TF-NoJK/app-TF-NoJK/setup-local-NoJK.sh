#!/bin/bash

echo "🚀 Iniciant configuració inicial de CD/CI local ..."

# Crear estructura de directoris
mkdir -p {terraform,gitea_data,registry_data}
mkdir -p app/{src,tests}


# Iniciar serveis Docker
echo "🐳 Esborrant elements anteriors de Docker..."
docker network prune -f
docker ps -q | xargs docker stop &> /dev/null
docker ps -a -q | xargs docker rm &> /dev/null

# Configurar repositori Git local
#echo "📦 Configurant repositori Git local..."
#cd repositori-local
#git init --bare
#cd ..

# Esperar que els serveis estiguin preparats
echo "⏳ Esperant que Registry Docker estigui preparat..."
sleep 15

# Configurar Docker Registry insecure (per a localhost)
echo "🔧 Configurant Docker daemon per a registry insegur..."
if [ -f /etc/docker/daemon.json ]; then
  echo "  Actualitzant daemon.json existent..."
else
  echo '{
    "insecure-registries": ["localhost:5000", "registry-local:5000"]
  }' | sudo tee /etc/docker/daemon.json
fi

# Reiniciar Docker si està disponible
if command -v systemctl &> /dev/null; then
  echo "🔄 Reiniciant Docker daemon..."
  sudo systemctl daemon-reload
  sudo systemctl restart docker
  sleep 5
fi

# Provar connexions
echo "🐳 Esborrant elements anteriors de Docker..."
docker-compose up -d
echo "🔍 Provant connexions als serveis..."
# Provar Docker Registry
if curl -s http://localhost:5000/v2/_catalog > /dev/null; then
  echo "✅ Docker Registry funcionant correctament"
else
  echo "⚠️  Docker Registry podria tenir problemes"
fi


echo "✅ Configuració local completada!"
echo ""
echo "📊 PANEL DE CONTROL:"
echo "==================="
echo "🐱 Gitea (Git local): http://localhost:3000"
echo "🐳 Docker Registry:   http://localhost:5000/v2/_catalog"
echo ""
echo "🔐 CREDENCIALS PER DEFECTE:"
echo "---------------------------"
echo "Docker Registry:    no authentication per defecte"
echo "Gitea:              (primer login: configurar administrador)"
