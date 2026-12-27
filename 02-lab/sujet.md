# Lab 2 : application en trois niveaux sur réseaux segmentés (Terraform + libvirt)

## Contexte

Le lab 1 déployait deux VM sur un réseau unique, avec un bloc de code par type de ressource. Ce lab 2 reprend la même base et la fait évoluer vers une infrastructure plus proche d'un cas réel : **trois niveaux d'application, deux réseaux séparés** et du **code réutilisable** sous forme de module.

Tu vas le faire **toi-même, étape par étape**. Ce document est l'objectif à atteindre, pas la solution.

## Objectifs d'apprentissage

- Écrire et appeler un **module** Terraform (entrées, sorties, appels multiples).
- Déployer une **segmentation réseau** et la prouver par des tests de connectivité.
- Générer plusieurs ressources à partir de données avec `for_each`, `locals` et les expressions `for`.
- **Valider les entrées** (blocs `validation`) et tester le code avant de déployer.
- **Durcir** les VM au premier démarrage (cloud-init) et limiter leur surface d'attaque.
- **Analyser la sécurité du code** avec un scanner d'IaC et justifier chaque exception.
- Faire évoluer un état existant sans tout recréer (`moved`).

## Prérequis

- Lab 1 terminé : code commité et poussé, image Ubuntu **vérifiée par empreinte SHA-256**.
- `terraform destroy` exécuté dans `01-lab/` (ou plan d'adressage différent) : les deux labs ne doivent pas partager le même réseau ni les mêmes noms de VM.
- Ressources disponibles : environ 3 VM de 1 Gio de RAM et de 10 Gio de disque, plus les images de base.
- Un scanner d'IaC installé : [Trivy](https://trivy.dev) (`trivy config`) **ou** [Checkov](https://www.checkov.io).
- Terraform et provider aux mêmes versions que le lab 1, ou plus récentes en le justifiant.

## Architecture visée

```
        Internet
           │  (NAT de l'hôte)
     ┌─────┴─────┐
     │  réseau   │  front   10.20.1.0/24   NAT, DHCP
     │  front    │
     └──┬─────┬──┘
        │     │
      web     app ───────────┐
                             │   réseau back   10.20.2.0/24
                       ┌─────┴─────┐          isolé : pas de NAT,
                       │  réseau   │          pas de sortie vers l'hôte
                       │  back     │
                       └─────┬─────┘
                             │
                             db
```

- `web` : une interface, sur `front`.
- `app` : **deux** interfaces, sur `front` et sur `back`.
- `db` : une interface, sur `back` uniquement.

## Cahier des charges

### Réseaux

1. Deux réseaux dédiés, créés avec **une seule ressource générique** (`for_each` sur une variable).
2. `front` avec NAT et DHCP, `back` **isolé** (aucun accès Internet).
3. Les plages sont des variables validées. Elles ne chevauchent ni le lab 1, ni `192.168.122.0/24`, ni le Wi-Fi, ni VirtualBox.
4. Noms de pont de 15 caractères maximum, différents de `virbr0` et `vboxnet0`.

### Module `vm`

1. Le module crée, pour **une** VM : son volume (overlay de l'image de base), son disque cloud-init, le volume ISO et le domaine.
2. Ses entrées, au minimum : nom, mémoire, vCPU, taille de disque, utilisateur, clé SSH publique, liste de réseaux, chemin du socle.
3. Ses sorties, au minimum : nom, identifiant du domaine, adresse IP par réseau.
4. Il est appelé **trois fois** (`web`, `app`, `db`), sans copier le code.
5. Le socle (image Ubuntu) est créé **une seule fois**, hors du module.

### Variables

- Une variable `vms` décrit les trois VM et leurs réseaux, sans valeur en dur dans le code.
- Chaque variable a un type et une description. Les unités sont dans les noms (`memory_mib`, `disk_size_gib`).
- Au moins **trois `validation`** : RAM minimale, CIDR valide, nom de VM conforme.
- `terraform.tfvars.example` commité. `terraform.tfvars` ignoré.

### Cloud-init et durcissement

1. Utilisateur par clé SSH uniquement, mot de passe verrouillé, login root par SSH désactivé.
2. Mises à jour de sécurité activées au premier démarrage.
3. Pare-feu dans chaque VM, qui n'ouvre que les ports nécessaires : SSH, plus un port d'application par niveau (à choisir).
4. `db` n'accepte les connexions applicatives que depuis `app`.
5. Pas de secret dans le code, ni dans l'état, ni dans les sorties.

### Sorties

- Une table des adresses par VM et par réseau.
- Une commande SSH par VM. Les VM de `back` sont atteintes **en passant par `app`** : à toi de choisir comment.

## Structure attendue du dépôt

```
02-lab/
├── main.tf                    # Réseaux, socle, appels du module
├── outputs.tf
├── providers.tf
├── terraform.tf
├── variables.tf
├── terraform.tfvars.example
├── .terraform.lock.hcl
├── modules/
│   └── vm/
│       ├── main.tf
│       ├── outputs.tf
│       └── variables.tf
├── tests/                     # optionnel, voir le bonus
└── README.md
```

## Étapes proposées

1. **Bilan du lab 1** : relis ton code, liste ce qui se répète, ce qui est en dur, ce qui manque de validation.
2. **Plan d'adressage** : choisis tes deux réseaux et tes ports. Note tes choix et leur justification.
3. **Le module** : écris-le avec une seule VM, teste-le seul, puis généralise.
4. **Les réseaux** : crée `front` et `back` avec une seule ressource, vérifie leurs propriétés avec `virsh net-dumpxml`.
5. **Les appels** : appelle le module trois fois, depuis une variable.
6. **Le durcissement** : cloud-init, pare-feu et ports, puis vérifie depuis l'intérieur de chaque VM.
7. **Les validations** : écris-les, puis casse volontairement chaque entrée pour voir le message d'erreur.
8. **Le scan** : lance l'analyseur d'IaC, lis le rapport, corrige ou documente chaque résultat.
9. **La reconstruction** : `terraform destroy`, puis `terraform apply`, sans aucune intervention manuelle.

## Matrice de connectivité attendue

| Depuis ↓ / Vers → | web | app | db | Internet |
|---|---|---|---|---|
| **hôte** | SSH | SSH | non | oui |
| **web** | | oui (port app) | **non** | oui |
| **app** | SSH | | oui (port db) | oui |
| **db** | non | oui (réponses) | | **non** |

Écris, pour chaque case « non », la **commande qui le prouve** et le résultat obtenu.

## Vérifications (checklist de fin de lab)

- [ ] `terraform fmt -check` et `terraform validate` passent.
- [ ] `terraform plan` après un `apply` affiche « No changes ».
- [ ] Chaque VM a un disque de la taille demandée (`lsblk`).
- [ ] La matrice de connectivité est vérifiée, avec preuve.
- [ ] `db` n'a aucune route vers Internet.
- [ ] Aucune clé privée ni `terraform.tfvars` dans le dépôt (`git ls-files`).
- [ ] Le rapport du scanner est joint et commenté.
- [ ] `terraform destroy` supprime tout, `apply` reconstruit tout.

## Manipulations à réaliser

1. Ajoute une quatrième VM **sans toucher au module**, uniquement dans les variables.
2. Change la RAM d'une VM. Que fait `plan` : modification sur place ou remplacement ?
3. Éteins une VM avec `virsh`, puis lance `plan`. Que détecte Terraform ?
4. Déplace tes ressources du lab 1 dans le module avec des blocs `moved`, puis observe que `plan` ne propose **aucune destruction**.
5. Mets une valeur invalide pour chaque `validation` et note le message affiché.

## Bonus

- Écris des tests avec `terraform test` (par exemple sur tes validations).
- Vérifie l'empreinte de l'image **dans le code** (bloc `check`, ou une source de données qui lit le fichier).
- Ajoute une console série au domaine et un modèle de CPU adapté.
- Sauvegarde l'état Terraform dans un stockage distant avec verrouillage (par exemple MinIO), et chiffre-le.
- Ajoute une VM de saut (bastion) comme seul point d'entrée SSH.

## Pièges à anticiper

- Les attributs du provider 0.9 sont des **objets imbriqués**, pas des blocs.
- `features = { acpi = true }` est obligatoire dans le domaine.
- L'unité de `memory` doit être explicite.
- Un volume créé à partir d'un fichier prend la **taille du fichier** : utilise des overlays.
- Un pare-feu hôte en `deny (routed)` bloque le NAT des VM.
- Un module appelé avec `for_each` change les adresses des ressources dans l'état : prévois les `moved`.

## Rendu

- Le dépôt `02-lab/` commité, avec un historique de commits lisible.
- Le tableau de la matrice de connectivité, rempli avec tes preuves.
- Le rapport du scanner et tes décisions (corrigé, accepté, reporté).
- Une section « Notes » de ce fichier avec ce que tu as appris et ce qui t'a bloqué.

## Notes

_À remplir pendant le lab._

## Références

- [Provider libvirt (Registry)](https://registry.terraform.io/providers/dmacvicar/libvirt/latest/docs)
- [Modules Terraform](https://developer.hashicorp.com/terraform/language/modules)
- [Guide de style Terraform](https://developer.hashicorp.com/terraform/language/style)
- [Format XML des réseaux libvirt](https://libvirt.org/formatnetwork.html)