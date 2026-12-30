output "name" {
  description = "Nom de la VM."
  value       = libvirt_domain.vm.name
}

output "ips" {
  description = "Adresses IP de la VM, dans l'ordre de ses interfaces."
  value       = [for i in var.interfaces : i.ip]
}

output "user" {
  description = "Utilisateur pour la connexion SSH."
  value       = var.user
}