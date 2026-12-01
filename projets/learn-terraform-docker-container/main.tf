terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.2.0"
    }
  }
}

provider "docker" {}

resource "docker_image" "nginx" {
  name         = "nginx:latest"
  keep_locally = false # permet de savoir si l'on dois conservée l'images ou pas
}

resource "docker_container" "nginx" {
    image = docker_image.nginx.image_id
    name  = var.container_name
    ports {
      internal = 80
      external = 8080
    }

}

