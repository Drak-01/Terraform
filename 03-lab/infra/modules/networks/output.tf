output "name" {
  description = "Nom du réseau, utilisé par la VM pour se brancher."
  value       = libvirt_network.net.name
}