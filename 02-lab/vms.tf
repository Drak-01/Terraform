# Une VM par élément de var.vms.
module "vm" {
  source   = "./modules/vm"
  for_each = var.vms

  name             = "l2-${each.key}"
  memory_mib       = each.value.memory_mib
  vcpu             = each.value.vcpu
  disk_size_gib    = each.value.disk_size_gib
  user             = each.value.user
  firewall_rules   = each.value.firewall_rules
  pool_name        = var.pool_name
  base_volume_path = libvirt_volume.base.path
  ssh_public_key   = file(pathexpand(var.ssh_public_key_path))
  interfaces = [
    for c in each.value.interfaces : {
      network = libvirt_network.lab_net[c.network].name
      mac     = c.mac
      ip      = c.ip
    }
  ]
}
