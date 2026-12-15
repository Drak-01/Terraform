# Lab 1 : mini-lab de 2 VM avec Terraform et libvirt

Premier lab Terraform : déployer **deux machines virtuelles** (`web` et `db`) sur un **réseau dédié**, avec le provider `dmacvicar/libvirt`. Toute l'infrastructure est décrite en code et peut être détruite puis recréée à l'identique.

- **Auteur** : Badra Aliou Keita
- **Provider** : `dmacvicar/libvirt` `~> 0.9.7` (réécriture 0.9 : attributs imbriqués, incompatible avec la 0.8)
- **Terraform** : `>= 1.17.0`
- **Hôte** : Linux avec KVM/libvirt, connexion locale `qemu:///system`

## Architecture

```
                       hôte (libvirt, NAT)
                              │
                     br-tf-lab  10.10.10.1/24
                       (réseau tf-lab, DHCP .10 à .200)
                  ┌───────────┴───────────┐
                  │                       │
               VM web                  VM db
            2 vCPU / 2 Gio          1 vCPU / 1 Gio
            disque 18 Gio           disque 18 Gio
            utilisateur vm-web      utilisateur vm-db
```

| Ressource Terraform | Rôle |
|---|---|
| `libvirt_network.lab_net` | Réseau dédié (pont, NAT, DHCP, domaine DNS) |
| `libvirt_volume.base` | Image Ubuntu 24.04, partagée en lecture seule |
| `libvirt_volume.disk` | Un disque par VM, en overlay (`backing_store`) de 18 Gio |
| `libvirt_cloudinit_disk.init` | Configuration cloud-init par VM (utilisateur, clé SSH, nom d'hôte) |
| `libvirt_volume.init` | ISO cloud-init envoyé dans le pool |
| `libvirt_domain.vm` | Les VM (`for_each` sur `var.vms`) |

## Structure du dépôt

```
01-lab/
├── main.tf                    # Réseau, volumes, cloud-init, domaines
├── outputs.tf                 # Adresses IP et commandes SSH
├── providers.tf               # Provider libvirt (URI de connexion)
├── terraform.tf               # Versions de Terraform et du provider
├── variables.tf               # Variables typées et documentées
├── terraform.tfvars.example   # Modèle de configuration (à copier)
├── .terraform.lock.hcl        # Versions et empreintes du provider (commité)
└── README.md
```

`terraform.tfvars`, `.terraform/` et les fichiers `*.tfstate*` ne sont **jamais** commités (voir `.gitignore`).

## Prérequis

1. **Libvirt fonctionne** et le pool `default` est actif :

   ```bash
   virsh -c qemu:///system list --all
   virsh -c qemu:///system pool-list --all
   virsh -c qemu:///system net-list --all
   ```

   L'URI s'écrit `qemu:///system` (trois barres obliques). Avec `qemu://.system`, libvirt cherche un hôte distant et échoue sur un certificat.

2. **Une image cloud Ubuntu 24.04** au format qcow2, dont l'**empreinte SHA-256 est vérifiée** avec le fichier `SHA256SUMS` publié par Ubuntu pour la même version.

3. **Une paire de clés SSH dédiée au lab** (la clé privée ne quitte jamais ta machine) :

   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/tf_lab-ed25519 -C "tf-lab-1"
   ```

4. **Un plan d'adressage libre.** Les plages suivantes sont à éviter : le Wi-Fi local, `192.168.122.0/24` (réseau `default` de libvirt), `10.0.2.0/24` et `192.168.56.0/24` (VirtualBox).

5. **De la place** : deux disques de 18 Gio représentent au plus 36 Gio, plus l'image de base. Vérifie avec `df -h /var/lib/libvirt/images`.

## Configuration

Copie le modèle et adapte les valeurs :

```bash
cp terraform.tfvars.example terraform.tfvars
```

| Variable | Rôle |
|---|---|
| `image_path` | Chemin du fichier image Ubuntu (`~` accepté) |
| `ssh_public_key_path` | Clé **publique** injectée dans les VM |
| `pool_name` | Pool de stockage libvirt |
| `network_name` | Nom du réseau (12 caractères maximum : le pont s'appelle `br-<nom>`) |
| `network_domain` | Domaine DNS interne (`lab.internal`) |
| `network_cidr` | Réseau entier, par exemple `10.10.10.0/24` (`.1` = passerelle) |
| `vms` | Table des VM : `memory_mib`, `vcpu`, `disk_size_gib`, `user` |

Les adresses des VM ne sont **pas** fixées : elles viennent du DHCP du réseau (plage `.10` à `.200`).

## Utilisation

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Les adresses arrivent une minute environ après le démarrage. Pour les lire :

```bash
terraform apply -refresh-only
terraform output
```

Connexion (adresse lue dans `terraform output`) :

```bash
ssh -i ~/.ssh/tf_lab-ed25519 vm-web@<ip de web>
ssh -i ~/.ssh/tf_lab-ed25519 vm-db@<ip de db>
```

## Vérifications

Côté hôte :

```bash
virsh -c qemu:///system list --all
virsh -c qemu:///system net-dhcp-leases tf-lab
virsh -c qemu:///system vol-info web.qcow2 --pool default
sudo qemu-img info --force-share --backing-chain /var/lib/libvirt/images/web.qcow2
```

Dans la VM :

```bash
hostname
lsblk                  # disque d'environ 18 Gio, racine agrandie
cloud-init status      # status: done
ping -c 3 <ip de db>
```

## Arrêt et suppression

```bash
virsh -c qemu:///system shutdown web     # arrêt propre (ACPI)
virsh -c qemu:///system shutdown db
terraform destroy                        # supprime tout ce que Terraform a créé
```

Avec `running = true` dans le code, un `terraform apply` redémarre des VM éteintes.

## Choix techniques

- **Disques en overlay.** Un socle partagé reçoit l'image, et chaque VM a un volume avec `backing_store`. Avec `create.content` seul, la capacité vient du fichier envoyé (3,5 Gio) : `disk_size_gib` serait ignorée. Compromis : le socle est un point unique de défaillance, il doit rester intact et en lecture seule.
- **Authentification par clé uniquement** : `ssh_pwauth = false` et `lock_passwd = true`.
- **`sudo` sans mot de passe** : acceptable pour un lab, à éviter en production.
- **Réseau en NAT**, avec un pont nommé explicitement (`br-<network_name>`) pour le retrouver facilement.
- **Seule la clé publique** passe dans le disque cloud-init.

## Pièges rencontrés

| Symptôme | Cause | Correction |
|---|---|---|
| `CA certificate ... does not exist` | URI `qemu://.system` | Utiliser `qemu:///system` |
| Disque de 3,5 Gio malgré `capacity = 18 Gio` | `capacity` ignorée quand `create.content` est présent | Socle + overlay avec `backing_store` |
| VM `running` mais sans adresse, `reboot` sans effet | ACPI absent de la définition du domaine | `features = { acpi = true }` |
| Mémoire interprétée en Kio | Unité par défaut de libvirt | `memory_unit = "MiB"` |
| Chemin `~/...` non trouvé | Terraform ne développe pas `~` | `pathexpand()` |
| `qemu-img info` : `Failed to get shared "write" lock` | VM en cours d'exécution | `--force-share` |

## Limites et pistes

- Le trafic des VM vers Internet peut être bloqué par un pare-feu hôte en `deny (routed)` (par exemple `ufw`) : il faut alors une règle précise pour le pont du lab.
- Le modèle de CPU par défaut est générique (`qemu64`) : tester `host-passthrough`.
- Ajouter une console série dans le domaine pour voir les messages de démarrage.
- Valider les entrées des variables (RAM minimale, CIDR valide) avec des blocs `validation`.

## Références

- [Provider libvirt (Registry)](https://registry.terraform.io/providers/dmacvicar/libvirt/latest/docs)
- [Guide de style Terraform](https://developer.hashicorp.com/terraform/language/style)
- [Format XML des réseaux libvirt](https://libvirt.org/formatnetwork.html)