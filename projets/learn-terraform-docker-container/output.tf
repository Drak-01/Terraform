output "Container_id" {
  description = "ID du container"
  value = docker_container.nginx.id
}

output "image_id" {
  description = "ID de l'image nginx"
  value = docker_image.nginx.id
}