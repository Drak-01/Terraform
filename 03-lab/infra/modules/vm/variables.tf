variable "base_volume_path" {
  type        = string
  description = "Chemin du volume socle (image Ubuntu) sur lequel s'appuie l'overlay."
}

variable "disk_size_gib" {
  type        = number
  description = "Taille du disque de la VM, en Gio."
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

variable "user" {
  type        = string
  description = "Utilisateur créé par cloud-init."
}

variable "vcpu" {
  type        = number
  description = "Nombre de vCPU de la VM."
}

variable "interfaces" {
  description = "Cartes réseau de la VM, une par réseau."
  type = list(object({
    network = string
    mac     = string
    ip      = string
  }))
}

variable "ssh_public_key" {
  type        = string
  description = "Contenu de la clé SSH publique autorisée dans la VM."
}

// Pour appliquer la règle pare-feu en isolant le réseau

variable "firewall_rules" {
  description = "Connexions entrantes autorisées. Tout le reste est refusé."
  type = list(object({
    source      = string
    port        = number
    description = string
  }))

  validation {
    condition = alltrue([
      for r in var.firewall_rules : can(cidrhost("${r.source}/32", 0))
    ])
    error_message = "Chaque source doit être une adresse IP, par exemple 10.10.2.1."
  }

  validation {
    condition = anytrue([
      for r in var.firewall_rules : r.port == 22
    ])
    error_message = "Il faut au moins une règle pour le port 22 (SSH)."
  }
}