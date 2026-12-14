# Exercice 1 : mini-lab de 2 VM sur un réseau isolé (Terraform + libvirt)

Premier exercice pratique pour apprendre Terraform avec le provider `dmacvicar/libvirt`.
Objectif : pouvoir recréer en une commande un petit lab de deux VM Linux sur un réseau dédié, et tout effacer proprement avec `terraform destroy`.

- **Niveau** : élève ingénieur, première pratique de Terraform
- **Durée estimée** : 2 à 3 h
- **Hyperviseur** : KVM/QEMU via libvirt (`qemu:///system`)

---

## 1. Scénario

Deux VM Linux, `web` et `db`, sont déployées sur un réseau libvirt dédié.
Toute l'infrastructure est décrite en code : réseau, disques, VM, accès SSH.
Elle doit être reproductible sur une autre machine avec seulement un fichier `terraform.tfvars` différent.

## 2. Prérequis

- [ ] Terraform (ou OpenTofu) installé
- [ ] libvirt/KVM fonctionnel : `virsh -c qemu:///system list --all` répond sans erreur
- [ ] Mon utilisateur peut gérer libvirt (groupe `libvirt`, ou équivalent)
- [ ] Un pool de stockage actif (par exemple `default`) : `virsh pool-list --all`
- [ ] Une cloud image Debian ou Ubuntu (`.qcow2` / `.img`) téléchargée en local
- [ ] Une paire de clés SSH (`ssh-keygen -t ed25519`)

## 3. Ce qu'il faut construire

1. **Un réseau libvirt dédié** (ressource `libvirt_network`) : sous-réseau au choix (par exemple `10.10.10.0/24`), DHCP activé, nom de domaine local. Ne pas utiliser le réseau `default`.
2. **Un volume par VM** (`libvirt_volume`), créé à partir de la cloud image.
3. **Deux domains** (`libvirt_domain`) générés avec `for_each` à partir d'une seule variable de type map. Chaque VM a sa propre RAM et son propre nombre de vCPU, sans duplication de code.
   Exemple : `web = { memory = 1024, vcpu = 1 }` et `db = { memory = 2048, vcpu = 2 }`.
4. **cloud-init** : créer un utilisateur et injecter ma clé SSH publique (lue avec `file()` et `pathexpand()`). Chercher dans la doc du provider le nom exact de la ressource pour ma version.
5. **Des variables validées** : au moins un bloc `validation` (par exemple, RAM ≥ 512 Mio).
6. **Des outputs** : l'IP de chaque VM et la commande SSH prête à copier.

## 4. Structure du dépôt attendue

```
.
├── main.tf
├── variables.tf
├── outputs.tf
├── providers.tf              # bloc terraform {} + provider "libvirt"
├── terraform.tfvars.example  # exemple de valeurs, sans secret
├── .gitignore
└── README.md
```

`.gitignore` minimal :

```
.terraform/
*.tfstate
*.tfstate.*
terraform.tfvars
crash.log
```

## 5. Vérifications

- [ ] `terraform fmt -check` et `terraform validate` passent
- [ ] `terraform plan` ne montre que des créations au premier lancement
- [ ] `ssh` fonctionne vers `web` et vers `db` avec ma clé
- [ ] `web` peut faire un `ping` vers `db` (et inversement)
- [ ] `virsh list --all`, `virsh net-list --all` et `virsh vol-list <pool>` montrent bien mes ressources
- [ ] `terraform plan` juste après `apply` affiche « No changes »
- [ ] Après `terraform destroy`, il ne reste plus rien : VM, réseau, volumes

## 6. Manipulations pour comprendre

À faire une fois le lab fonctionnel, en notant ce que j'observe.

1. **Modifier la RAM de `db`**, puis lire le `plan`. La VM est-elle modifiée sur place ou recréée ? Pourquoi ?
2. **Inspecter le state** : `terraform state list`, puis `terraform state show` sur un domain. Comparer avec `virsh dumpxml <vm>`.
3. **Provoquer une dérive** : supprimer un volume à la main avec `virsh vol-delete`, puis lancer `terraform plan`. Que propose Terraform ?
4. **Changer le nom d'une VM** dans la map et lire le `plan`. Quelles ressources sont détruites puis recréées ?
5. **Détruire** avec `terraform destroy` et vérifier qu'il ne reste rien côté libvirt.

## 7. Bonus

- [ ] **Volumes en overlay** : un volume de base partagé, plus un petit volume par VM via `backing_store`.
- [ ] **Réseau isolé** : un second réseau sans accès Internet. `db` n'est branchée que sur celui-là, et `web` sert de passerelle (deux cartes réseau).
- [ ] **Module** : transformer le code des VM en module réutilisable `vm`.
- [ ] **Sécurité** : désactiver l'authentification SSH par mot de passe via cloud-init.

## 8. Livrables

- Le code Terraform dans ce dépôt, sans `terraform.tfvars` ni state.
- Ce README, complété avec la section ci-dessous.

## 9. Mes notes (à compléter)

### Commandes utilisées

```
terraform init
terraform plan
terraform apply
terraform destroy
```

### Ce que j'ai compris

- Rôle d'un `domain`, d'un `volume`, d'un `pool` et d'un `network` dans libvirt :
- Différence entre modification sur place et recréation d'une ressource :
- Rôle du fichier de state :

### Difficultés rencontrées et solutions

| Problème | Cause | Solution |
|---|---|---|
|  |  |  |

### Questions en suspens

-