locals {
  # Dossier qui contient un fichier par client.
  dossier_clients = "${path.module}/../clients"

  # 1. Ce que chaque client a commandé : alpha.yaml devient "alpha".
  commandes = {
    for f in fileset(local.dossier_clients, "*.yaml") :
    trimsuffix(f, ".yaml") => yamldecode(file("${local.dossier_clients}/${f}"))
  }

  # 2. Ce que contient chaque offre.
  offres = {
    S = { vcpu = 1, memory_mib = 1024, disk_size_gib = 10 }
    M = { vcpu = 2, memory_mib = 2048, disk_size_gib = 15 }
    L = { vcpu = 2, memory_mib = 4096, disk_size_gib = 20 }
  }

  # 3. La fiche complète : l'offre + ce qu'on calcule avec id.
  clients = {
    for nom, c in local.commandes : nom => merge(local.offres[c.offre], {
      reseau  = "l3-${nom}"
      cidr    = "10.30.${c.id}.0/24"
      hote    = "10.30.${c.id}.1"
      ip      = "10.30.${c.id}.10"
      mac     = format("52:54:00:03:%02x:10", c.id)
      cle_ssh = c.cle_ssh
      ports   = c.ports
    })
  }
}