# Lit les adresses obtenues par DHCP pour chaque VM.
data "libvirt_domain_interface_addresses" "vm" {
  for_each   = libvirt_domain.vm
  depends_on = [libvirt_domain.vm]

  domain = each.value.name
  source = "lease"
}

output "vm_ips" {
  description = "Adresse IP de chaque VM (bail DHCP), indexée par nom de VM."
  value = {
    for name, addrs in data.libvirt_domain_interface_addresses.vm :
    name => try(addrs.interfaces[0].addrs[0].addr, "aucune adresse pour le moment")
  }
}

output "vm_ssh_commands" {
  description = "Commande SSH pour se connecter à chaque VM."
  value = {
    for name, vm in var.vms :
    name => "ssh -i ${trimsuffix(var.ssh_public_key_path, ".pub")} ${vm.user}@${try(data.libvirt_domain_interface_addresses.vm[name].interfaces[0].addrs[0].addr, "<ip>")}"
  }
}