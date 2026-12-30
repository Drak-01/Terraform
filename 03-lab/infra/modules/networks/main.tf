# Un réseau par client : pont, sortie Internet et DHCP avec IP réservées.
resource "libvirt_network" "net" {
  name      = var.name
  autostart = true

  bridge = {
    name = "br-${var.name}"
  }

  forward = var.nat ? { mode = "nat" } : null

  ips = [
    {
      address = cidrhost(var.cidr, 1)
      netmask = cidrnetmask(var.cidr)

      dhcp = {
        ranges = [
          {
            start = cidrhost(var.cidr, 10)
            end   = cidrhost(var.cidr, 200)
          }
        ]
        hosts = var.hosts
      }
    }
  ]
}