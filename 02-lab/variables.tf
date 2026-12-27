variable "image_path" {
  type        = string
  description = "Chemin du fichier image cloud Ubuntu (qcow2) qui sert de base aux volumes des VM."
}

variable "pool_name" {
  type        = string
  description = "Nom du pool de stockage libvirt où sont créés les volumes."
}

variable "ssh_public_key_path" {
  type        = string
  description = "Chemin de la clé SSH publique autorisée dans les VM."
}

variable "networks" {
  description = "Réseaux du lab, indexés par nom. cidr = plage entière, nat = accès à Internet."
  type = map(object({
    cidr = string
    nat  = bool
  }))
}

variable "vms" {
  description = "VM à créer, indexées par nom. RAM en Mio, disque en Gio, une interface par réseau."
  type = map(object({
    memory_mib    = number
    vcpu          = number
    disk_size_gib = number
    user          = string
    firewall_rules = list(object({
      source      = string
      port        = number
      description = string
    }))
    interfaces = list(object({
      network = string
      mac     = string
      ip      = string
    }))
  }))
}

