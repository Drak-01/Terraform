resource "libvirt_network" "lab_net" {
  name      = var.network_name
  autostart = true

  domain = {
    name = var.network_domain
  }

  bridge = {
    name = "br-${var.network_name}"
  }

  forward = {
    mode = "nat"
  }

  ips = [
    {
      address = cidrhost(var.network_cidr, 1)
      netmask = cidrnetmask(var.network_cidr)
      dhcp = {
        ranges = [
          {
            start = cidrhost(var.network_cidr, 10)
            end   = cidrhost(var.network_cidr, 200)
          }
        ]
      }
    }
  ]
}