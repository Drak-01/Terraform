module "network" {
  source   = "./modules/networks"
  for_each = local.clients

  name = each.value.reseau
  cidr = each.value.cidr
  hosts = [{
    mac = each.value.mac,
    ip  = each.value.ip
  }]
}

# Image Ubuntu de base, partagée par toutes les VM.
resource "libvirt_volume" "base" {
  name = "l3-ubuntu-24.04-base.qcow2"
  pool = var.pool_name

  target = {
    format = { type = "qcow2" }
  }

  create = {
    content = { url = pathexpand(var.image_path) }
  }
}

# Un VPS par client.
module "vm" {
  source   = "./modules/vm"
  for_each = local.clients

  name             = "l3-${each.key}"
  vcpu             = each.value.vcpu
  memory_mib       = each.value.memory_mib
  disk_size_gib    = each.value.disk_size_gib
  pool_name        = var.pool_name
  base_volume_path = libvirt_volume.base.path
  user             = var.admin_user
  ssh_public_key   = file(pathexpand(var.ssh_public_key_path))

  interfaces = [{
    network = module.network[each.key].name
    mac     = each.value.mac
    ip      = each.value.ip
  }]

  firewall_rules = [{
    source      = each.value.hote
    port        = 22
    description = "SSH depuis mon PC"
  }]
}