resource "docker_network" "tf_app_net" {
  name   = "taskflow-tf-net"
  driver = "bridge"

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "managed_by"
    value = "terraform"
  }
}

resource "docker_container" "tf_postgres" {
  name    = "taskflow-tf-postgres"
  image   = "postgres:16-alpine"
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${var.db_password}",
  ]

  mounts {
    target    = "/docker-entrypoint-initdb.d/init.sql"
    source    = abspath("${path.module}/../backend/db/init.sql")
    type      = "bind"
    read_only = true
  }

  networks_advanced {
    name    = docker_network.tf_app_net.name
    aliases = ["postgres"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "tf_redis" {
  name    = "taskflow-tf-redis"
  image   = "redis:7-alpine"
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.tf_app_net.name
    aliases = ["redis"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "tf_backend" {
  name    = "taskflow-tf-backend"
  image   = "localhost:5000/ssed-backend:1.0.0"
  restart = "unless-stopped"

  depends_on = [
    docker_container.tf_postgres,
    docker_container.tf_redis,
  ]

  env = [
    "PORT=3000",
    "DATABASE_URL=postgresql://${var.db_user}:${var.db_password}@postgres:5432/${var.db_name}",
    "REDIS_URL=redis://redis:6379",
    "JWT_SECRET=${var.jwt_secret}",
  ]

  networks_advanced {
    name    = docker_network.tf_app_net.name
    aliases = ["backend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "backend"
  }

  labels {
    label = "env"
    value = var.environment
  }
}

resource "docker_container" "tf_frontend" {
  name    = "taskflow-tf-frontend"
  image   = "localhost:5000/ssed-frontend:1.0.0"
  restart = "unless-stopped"

  depends_on = [
    docker_container.tf_backend,
  ]

  ports {
    internal = 80
    external = var.frontend_host_port
  }

  networks_advanced {
    name    = docker_network.tf_app_net.name
    aliases = ["frontend"]
  }

  labels {
    label = "project"
    value = "taskflow"
  }

  labels {
    label = "tier"
    value = "frontend"
  }

  labels {
    label = "env"
    value = var.environment
  }
}
