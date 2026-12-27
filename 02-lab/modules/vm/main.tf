# Le Disque système : overlay posé sur le socle partagé
resource "libvirt_volume" "disk" {
  name     = "${var.name}.qcow2"
  pool     = var.pool_name
  capacity = var.disk_size_gib * 1024 * 1024 * 1024

  target = {
    format = {
      type = "qcow2"
    }
  }

  backing_store = {
    path = var.base_volume_path
    format = {
      type = "qcow2"
    }
  }
}

# Configuration cloud-init : utilisateur, clé SSH publique, nom d'hôte, réseau.
resource "libvirt_cloudinit_disk" "init" {
  name = "${var.name}-init"

  user_data = join("\n", [
    "#cloud-config",
    yamlencode({
      hostname   = var.name
      ssh_pwauth = false
      users = [
        {
          name                = var.user
          shell               = "/bin/bash"
          sudo                = "ALL=(ALL) NOPASSWD:ALL"
          lock_passwd         = true
          ssh_authorized_keys = [trimspace(var.ssh_public_key)]
        }
      ]
      runcmd = concat(
        ["ufw default deny incoming"],
        [
          for r in var.firewall_rules :
          "ufw allow from ${r.source} to any port ${r.port} proto tcp comment '${r.description}'"
        ],
        ["ufw --force enable"],
      )
    }),
  ])

  meta_data = yamlencode({
    instance-id    = var.name
    local-hostname = var.name
  })

  # Active toutes les cartes, reconnues par leur MAC.
  network_config = yamlencode({
    version = 2
    ethernets = {
      for i, c in var.interfaces : "card${i}" => {
        match = { macaddress = c.mac }
        dhcp4 = true
      }
    }
  })
}

#  ISO cloud-init, envoyée dans le pool pour être attachée à la VM.

resource "libvirt_volume" "init" {
  name = "${var.name}-init.iso"
  pool = var.pool_name

  create = {
    content = {
      url = libvirt_cloudinit_disk.init.path
    }
  }
}

# Machine virtuelle : assemble le disque, l'ISO cloud-init et les cartes réseau.
resource "libvirt_domain" "vm" {
  name        = var.name
  type        = "kvm"
  memory      = var.memory_mib
  memory_unit = "MiB"
  vcpu        = var.vcpu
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
        source = { file = { file = libvirt_volume.disk.path } }
        target = { dev = "vda", bus = "virtio" }
      },
      {
        # ISO cloud-init
        device = "cdrom"
        driver = { type = "raw" }
        source = { file = { file = libvirt_volume.init.path } }
        target = { dev = "sda", bus = "sata" }
      },
    ]

    # Une carte par élément de var.interfaces
    interfaces = [
      for c in var.interfaces : {
        mac    = { address = c.mac }
        model  = { type = "virtio" }
        source = { network = { network = c.network } }
      }
    ]
  }
}
