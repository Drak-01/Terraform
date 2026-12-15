variable "image_path" {
  type        = string
  description = "Chemin du fichier image cloud Ubuntu (qcow2) qui sert de base aux volumes des VM."
}

variable "ssh_public_key_path" {
  type        = string
  description = "Chemin de la clé SSH publique injectée dans les VM via cloud-init."
}

variable "pool_name" {
  type        = string
  description = "Nom du pool de stockage libvirt où sont créés les volumes."
}

variable "network_name" {
  type        = string
  description = "Nom du réseau libvirt dédié au lab."
}

variable "network_domain" {
  type        = string
  description = "Le domaine DNS interne (par exemple lab.local)."
}

variable "network_cidr" {
  type        = string
  description = "La plage du réseau entier au format CIDR (par exemple 10.10.10.0/24), .1 étant la passerelle."
}

variable "vms" {
  description = "VMs à créer, indexées par nom. memory_mib en Mio, vcpu en nombre de vCPU, disk_size_gib en Gio, user = utilisateur créé par cloud-init."
  type = map(object({
    memory_mib    = number
    vcpu          = number
    user          = string
    disk_size_gib = number
  }))
}
