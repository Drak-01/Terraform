variable "name" {
  type        = string
  description = "Nom du réseau, par exemple l3-alpha."

  validation {
    condition     = length(var.name) <= 12
    error_message = "Le nom du réseau ne doit pas dépasser 12 caractères."
  }
}

variable "cidr" {
  type        = string
  description = "Plage d'adresses du réseau, par exemple 10.30.1.0/24."

  validation {
    condition     = can(cidrhost(var.cidr, 0))
    error_message = "cidr doit être une plage valide, par exemple 10.30.1.0/24."
  }
}

variable "nat" {
  type        = bool
  description = "true : le réseau sort sur Internet. false : le réseau est isolé."
  default     = true
}

variable "hosts" {
  type = list(object({
    mac = string
    ip  = string
  }))
  description = "Adresses IP réservées, une par carte réseau."
}