terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# Xarxa Docker per a l'aplicació
resource "docker_network" "app_network" {
  name = "app-network-local-${var.app_version}"
  driver = "bridge"
}

# Base de dades PostgreSQL (alternativa a MySQL)
resource "docker_image" "postgres" {
  name = "postgres:15-alpine"
  keep_locally = true
}

resource "docker_container" "postgres" {
  name  = "postgres-db"
  image = docker_image.postgres.image_id
  
  networks_advanced {
    name = docker_network.app_network.name
  }
  
  env = [
    "POSTGRES_PASSWORD=postgres123",
    "POSTGRES_DB=appdb",
    "POSTGRES_USER=appuser"
  ]
  
  volumes {
    container_path = "/var/lib/postgresql/data"
    host_path      = abspath("../data/postgres")
  }
  
  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U appuser -d appdb"]
    interval = "10s"
    timeout  = "5s"
    retries  = 5
  }
}

# Aplicació principal amb Docker Registry local
resource "docker_image" "app" {
  #name = "${var.docker_registry}/app:${var.app_version}"
  name = "${var.docker_registry}/app:latest"
  keep_locally = true
  
  #  build {
  #  context = abspath("../app")
  #  tag     = ["${var.docker_registry}/app:${var.app_version}", "app:latest"]
  #}}
}

resource "docker_container" "app" {
  name  = "app-container-v2"
  image = docker_image.app.name
  
  networks_advanced {
    name = docker_network.app_network.name
  }
  
  ports {
    internal = 3000
    external = 8084
  }
  
  env = [
    "DATABASE_URL=postgresql://appuser:postgres123@postgres-db:5432/appdb",
    "APP_VERSION=${var.app_version}",
    "NODE_ENV=production",
    "PORT=3000",
    "LOG_LEVEL=info"
  ]
  
  depends_on = [
    docker_container.postgres
  ]
  
  healthcheck {
    test     = ["CMD", "curl", "-f", "http://localhost:3000/health"]
    interval = "30s"
    timeout  = "10s"
    retries  = 3
  }
  
  # Exposar logs
  logs = true
}

# Servei de monitorització (Opcional)
resource "docker_image" "prometheus" {
  name = "prom/prometheus:latest"
  keep_locally = true
}


resource "docker_volume" "data_volume" {
  name = "prometheus_data"
}

resource "docker_container" "prometheus" {
  name  = "prometheus-local"
  image = docker_image.prometheus.image_id
  
  networks_advanced {
    name = docker_network.app_network.name
  }
  
  ports {
    internal = 9090
    external = 9090
  }
  #volumes {
  #  volume_name = docker_volume.data_volume.name
  #  container_path = "/etc/prometheus"
  #  host_path      = abspath("../monitoring/")
  #}
  
    command = [
    "--config.file=/etc/prometheus/prometheus.yml",
    "--storage.tsdb.path=/prometheus",
    "--web.console.libraries=/etc/prometheus/console_libraries",
    "--web.console.templates=/etc/prometheus/consoles",
    "--web.enable-lifecycle"
  ]
}

# Variables actualitzades
variable "app_version" {
  description = "Versió de l'aplicació"
  type        = string
  default     = "1.0.0"
}

variable "docker_registry" {
  description = "Registry Docker local"
  type        = string
  default     = "localhost:5000"
}

variable "environment" {
  description = "Entorn de desplegament"
  type        = string
  default     = "local"
}

variable "database_password" {
  description = "Contrasenya de la base de dades"
  type        = string
  default     = "postgres123"
  sensitive   = true
}


# Outputs actualitzats
output "application_url" {
  value = "http://localhost:8084"
}

output "api_status" {
  value = "http://localhost:8084/api/status"
}

output "health_check_url" {
  value = "http://localhost:8084/health"
}

output "monitoring_url" {
  value = "http://localhost:9090"
}

output "database_info" {
  value = "PostgreSQL disponible a postgres-db:5432"
}

output "docker_registry_info" {
  value = "Registry local: ${var.docker_registry}"
}
