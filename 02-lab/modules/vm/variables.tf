variable "base_volume_path" {
  type        = string
  description = "Chemin du volume socle (image Ubuntu) sur lequel s'appuie l'overlay."
}

variable "disk_size_gib" {
  type        = number
  description = "Taille du disque de la VM, en Gio."
}

variable "interfaces" {
  description = "Cartes réseau de la VM, une par réseau."
  type = list(object({
    network = string
    mac     = string
    ip      = string
  }))
}

variable "memory_mib" {
  type        = number
  description = "Mémoire de la VM, en Mio (512 au minimum)."

  validation {
    condition     = var.memory_mib >= 512
    error_message = "memory_mib doit valoir au moins 512 Mio."
  }
}

variable "name" {
  type        = string
  description = "Nom de la VM, repris pour ses volumes."
}

variable "pool_name" {
  type        = string
  description = "Nom du pool de stockage libvirt où sont créés les volumes."
}

variable "service_port" {
  type        = number
  description = "Port de l'application, à ouvrir dans le pare-feu de la VM."
}

variable "ssh_public_key" {
  type        = string
  description = "Contenu de la clé SSH publique autorisée dans la VM."
}

variable "user" {
  type        = string
  description = "Utilisateur créé par cloud-init."
}

variable "vcpu" {
  type        = number
  description = "Nombre de vCPU de la VM."
}