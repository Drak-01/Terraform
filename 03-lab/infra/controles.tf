# Vérifie les fichiers clients avant de toucher à l'infrastructure.
resource "terraform_data" "controles" {
  lifecycle {
    precondition {
      condition = alltrue([
        for c in local.commandes : contains(keys(local.offres), c.offre)
      ])
      error_message = "Offre inconnue dans un fichier client. Offres possibles : ${join(", ", keys(local.offres))}."
    }

    precondition {
      condition     = length(distinct([for c in local.commandes : c.id])) == length(local.commandes)
      error_message = "Deux clients ont le même id. Chaque id doit être unique."
    }

    precondition {
      condition = alltrue([
        for c in local.commandes : c.id >= 1 && c.id <= 254
      ])
      error_message = "Un id est hors limites. Choisis un nombre entre 1 et 254."
    }

    precondition {
      condition = alltrue([
        for c in local.commandes : startswith(c.cle_ssh, "ssh-")
      ])
      error_message = "Une clé SSH est invalide. Colle le contenu du fichier .pub, qui commence par ssh-."
    }
  }
}