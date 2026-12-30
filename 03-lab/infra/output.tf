output "serveurs" {
  description = "Serveurs livrés : adresse, utilisateur et ports, pour l'inventaire Ansible."
  value = {
    for nom, vm in module.vm : nom => {
      ip    = vm.ips[0]
      user  = vm.user
      ports = local.clients[nom].ports
    }
  }
}