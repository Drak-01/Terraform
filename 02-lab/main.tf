# Réseaux du lab : un par élément de var.networks.
resource "libvirt_network" "lab_net" {
  for_each = var.networks

  name      = "l2-${each.key}"
  autostart = true

  bridge = {
    name = "br-l2-${each.key}"
  }

  # NAT seulement si demandé. Sans forward, le réseau est isolé.
  forward = each.value.nat ? { mode = "nat" } : null

  ips = [{
    address = cidrhost(each.value.cidr, 1)
    netmask = cidrnetmask(each.value.cidr)
    dhcp = {
      ranges = [{
        start = cidrhost(each.value.cidr, 10)
        end   = cidrhost(each.value.cidr, 200)
      }]
      # Adresses fixes : une réservation par carte branchée sur ce réseau.
      hosts = [
        for c in local.cards : {
          name = c.name
          mac  = c.mac
          ip   = c.ip
        } if c.network == each.key
      ]
    }
  }]
}


# Socle partagé : image Ubuntu, base des disques de toutes les VM.
resource "libvirt_volume" "base" {
  name = "l2-ubuntu-24.04-base.qcow2"
  pool = var.pool_name

  target = {
    format = {
      type = "qcow2"
    }
  }

  create = {
    content = {
      url = pathexpand(var.image_path)
    }
  }
}