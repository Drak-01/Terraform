# Réseau dédié au lab (NAT, DHCP), dérivé de network_cidr.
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

# Socle partagé : reçoit l'image Ubuntu, en lecture seule pour les VM.
resource "libvirt_volume" "base" {
  name = "ubuntu-24.04-base.qcow2"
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

# Overlay par VM : taille propre (18 Gio), ne contient que ses différences.
resource "libvirt_volume" "disk" {
  for_each = var.vms

  name     = "${each.key}.qcow2"
  pool     = var.pool_name
  capacity = each.value.disk_size_gib * 1024 * 1024 * 1024

  target = {
    format = {
      type = "qcow2"
    }
  }

  backing_store = {
    path = libvirt_volume.base.path
    format = {
      type = "qcow2"
    }
  }
}

# Disque cloud-init : un par VM (utilisateur, clé SSH publique, nom d'hôte).
resource "libvirt_cloudinit_disk" "init" {
  for_each = var.vms

  name = "${each.key}-init"

  user_data = join("\n", [
    "#cloud-config",
    yamlencode({
      hostname   = each.key
      ssh_pwauth = false
      users = [
        {
          name                = each.value.user
          shell               = "/bin/bash"
          sudo                = "ALL=(ALL) NOPASSWD:ALL"
          lock_passwd         = true
          ssh_authorized_keys = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
        }
      ]
    }),
  ])

  meta_data = yamlencode({
    instance-id    = each.key
    local-hostname = each.key
  })
}

# ISO cloud-init envoyé dans le pool (un par VM).
resource "libvirt_volume" "init" {
  for_each = var.vms

  name = "${each.key}-init.iso"
  pool = var.pool_name

  create = {
    content = {
      url = libvirt_cloudinit_disk.init[each.key].path
    }
  }
}

# Machines virtuelles.
resource "libvirt_domain" "vm" {
  for_each = var.vms

  name        = each.key
  type        = "kvm"
  memory      = each.value.memory_mib
  memory_unit = "MiB"
  vcpu        = each.value.vcpu
  running     = true

  features = {
    acpi = true
  }

  os = {
    type         = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
    boot_devices = [{ dev = "hd" }]
  }

  devices = {
    disks = [
      {
        # Disque système
        driver = { type = "qcow2" }
        source = { file = { file = libvirt_volume.disk[each.key].path } }
        target = { dev = "vda", bus = "virtio" }
      },
      {
        # ISO cloud-init
        device = "cdrom"
        driver = { type = "raw" }
        source = { file = { file = libvirt_volume.init[each.key].path } }
        target = { dev = "sda", bus = "sata" }
      },
    ]

    interfaces = [
      {
        model  = { type = "virtio" }
        source = { network = { network = libvirt_network.lab_net.name } }
      },
    ]
  }
}