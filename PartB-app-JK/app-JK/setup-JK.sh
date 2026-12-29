#!/bin/bash

echo "🚀 Iniciant configuració inicial de CD/CI local ..."

# Crear estructura de directoris
#mkdir -p {jenkins_home,ansible,terraform,production,gitea_data,registry_data,artifactory_data,repositori-local,minio_data}
mkdir -p {jenkins_home,terraform,gitea_data,registry_data,repositori-local}
mkdir -p app/{src,tests}

# Iniciar serveis Docker
echo "🐳 Eliminant  contenidors antics..."
docker ps -q | xargs docker stop &> /dev/null
docker ps -a -q | xargs docker rm &> /dev/null
docker network prune -f
docker-compose up -d

# Configurar repositori Git local
echo "📦 Configurant repositori Git local..."
cd repositori-local
git init --bare
cd ..

# Esperar que Jenkins estigui actiu
echo "⏳ Esperant que Jenkins estigui preparat..."
while ! curl -s http://localhost:8080 > /dev/null; do
  echo "  Jenkins encara no està llest, esperant 10 segons..."
  sleep 10
done

# Configurar Jenkins localment
# wget http://localhost:8080/jnlpJars/jenkins-cli.jar
# Afegit ja que jenkinks-cli està en el servidor però amb altres.
docker exec --user root jenkins-local apt -y update
docker exec --user root jenkins-local apt -y install wget npm docker.io
docker exec --user root jenkins-local chmod 666 /var/run/docker.sock
docker exec --user root jenkins-local wget -O /tmp/terraform.zip https://releases.hashicorp.com/terraform/1.14.3/terraform_1.14.3_linux_amd64.zip
docker exec --user root jenkins-local unzip -d /tmp /tmp/terraform.zip
docker exec --user root jenkins-local mv /tmp/terraform /usr/bin 

docker  exec jenkins-local wget http://localhost:8080/jnlpJars/jenkins-cli.jar -O /var/jenkins_home/war/WEB-INF/jenkins-cli.jar
# pipeline es necessari pero ja s'instal·la. entar en http://localhost:8080 i fer update dels plugin
JENKINS_CLI="docker exec jenkins-local java -jar /var/jenkins_home/war/WEB-INF/jenkins-cli.jar -s http://localhost:8080/"

echo "📦 Instal·lant plugins de Jenkins..."
$JENKINS_CLI install-plugin git ansible terraform docker-workflow workflow-aggregator artifactory build-timestamp -restart
# El -restart tanca el contenidor
sleep 5
docker restart jenkins-local

# Esperar que els altres serveis estiguin preparats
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


echo "🐳 Reiniciant contenidors ..."
docker-compose up -d


# Configurar credencials locals a Jenkins  -  el plugin cloubees esta deprecated - utilizar credentials u otro User/Passwd
# En este proyecto se itrodujo manualmente en Jenkins   
echo "🔐 Recordar de Configurar els credencials a Jenkins..."

# Credencials per a Docker Registry
#cat > /tmp/registry-credentials.xml << 'REGISTRY_CREDS'
#<com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl plugin="credentials@2.6.1">
#  <scope>GLOBAL</scope>
#  <id>docker-registry-creds</id>
#  <username>admin</username>
#  <password>admin123</password>
#  <description>Credencials per a Docker Registry local</description>
#</com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl>
#REGISTRY_CREDS

#$JENKINS_CLI create-credentials-by-xml system::system::jenkins _ < /tmp/registry-credentials.xml

# Credencials per a Git local
#cat > /tmp/git-credentials.xml << 'GIT_CREDS'
#<com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl plugin="credentials@2.6.1">
#  <scope>GLOBAL</scope>
#  <id>local-git-credentials</id>
#  <username>jenkins</username>
#  <password>jenkins123</password>
#  <description>Credencials per a Git local</description>
#</com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl>
#GIT_CREDS

#$JENKINS_CLI create-credentials-by-xml system::system::jenkins _ < /tmp/git-credentials.xml

# Configurar Artifactory a Jenkins
#echo "🎨 Configurant Artifactory..."
#cat > /tmp/artifactory-config.xml << 'ARTIFACTORY'
#<?xml version='1.1' encoding='UTF-8'?>
#<org.jfrog.hudson.ArtifactoryBuilder plugin="artifactory@3.13.2">
#  <useCredentialsPlugin>true</useCredentialsPlugin>
#  <deployerCredentialsConfig>
#    <credentials>
#      <username>admin</username>
#      <password>password</password>
#    </credentials>
#    <credentialsId>artifactory-creds</credentialsId>
#    <ignoreCredentialPluginDisabled>false</ignoreCredentialPluginDisabled>
#  </deployerCredentialsConfig>
#  <artifactoryServers>
#    <org.jfrog.hudson.ArtifactoryServer>
#      <url>http://artifactory-local:8082</url>
#      <id>artifactory-local</id>
#      <timeout>300</timeout>
#      <bypassProxy>false</bypassProxy>
#      <connectionRetry>3</connectionRetry>
#    </org.jfrog.hudson.ArtifactoryServer>
#  </artifactoryServers>
#</org.jfrog.hudson.ArtifactoryBuilder>
#ARTIFACTORY

# Crear credencials per a Artifactory
#cat > /tmp/artifactory-creds.xml << 'ARTIFACTORY_CREDS'
#<com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl plugin="credentials@2.6.1">
#  <scope>GLOBAL</scope>
#  <id>artifactory-creds</id>
#  <username>admin</username>
#  <password>password</password>
#  <description>Credencials per a Artifactory local</description>
#</com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl>
#ARTIFACTORY_CREDS

#$JENKINS_CLI create-credentials-by-xml system::system::jenkins _ < /tmp/artifactory-creds.xml

# Provar connexions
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
echo "🤖 Jenkins:           http://localhost:8080"
echo "🐱 Gitea (Git local): http://localhost:3000"
echo "🐳 Docker Registry:   http://localhost:5000/v2/_catalog"
#echo "📦 MinIO (S3):        http://localhost:9001"
echo ""
echo "🔐 CREDENCIALS PER DEFECTE:"
echo "---------------------------"
echo "Jenkins:            admin / admin"
echo "Docker Registry:    no authentication per defecte"
#echo "MinIO:              minioadmin / minioadmin123"
echo "Gitea:              (primer login: configurar administrador)"
