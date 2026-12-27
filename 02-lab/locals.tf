locals {
  # Toutes les cartes réseau de toutes les VM, dans une seule liste.
  cards = flatten([
    for vm_name, vm in var.vms : [
      for c in vm.interfaces : {
        name    = vm_name
        network = c.network
        mac     = c.mac
        ip      = c.ip
      }
    ]
  ])
}