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
  description = "Chemin de la clé publique de l'administrateur, retirée à la livraison."
}

variable "admin_user" {
  type        = string
  description = "Compte administrateur créé au premier démarrage."
  default     = "adminvps"
}