terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
  }
}

provider "docker" {
  context  = "netology-057-mysql"
  ssh_opts = ["-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes"]
}

resource "random_password" "root" {
  length  = 24
  special = false
}

resource "random_password" "wordpress" {
  length  = 24
  special = false
}

resource "docker_image" "mysql" {
  name = "mysql:8"
}

resource "docker_container" "mysql" {
  name  = "netology-057-mysql"
  image = docker_image.mysql.image_id

  env = [
    "MYSQL_ROOT_PASSWORD=${random_password.root.result}",
    "MYSQL_DATABASE=wordpress",
    "MYSQL_USER=wordpress",
    "MYSQL_PASSWORD=${random_password.wordpress.result}",
    "MYSQL_ROOT_HOST=%",
  ]

  ports {
    internal = 3306
    external = 3306
    ip       = "127.0.0.1"
  }

  healthcheck {
    test         = ["CMD", "mysqladmin", "ping", "-h", "127.0.0.1", "--silent"]
    interval     = "5s"
    timeout      = "3s"
    retries      = 15
    start_period = "45s"
  }

  wait           = true
  wait_timeout   = 240
  remove_volumes = true
}
