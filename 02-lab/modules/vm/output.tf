output "domain_id" {
  description = "Identifiant unique (UUID) de la VM dans libvirt."
  value       = libvirt_domain.vm.uuid
}

output "ips" {
  description = "Adresses IP de la VM, indexées par nom de réseau."
  value       = { for c in var.interfaces : c.network => c.ip }
}

output "name" {
  description = "Nom de la VM."
  value       = libvirt_domain.vm.name
}