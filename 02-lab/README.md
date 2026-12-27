# Lab 2 : trois VM sur deux réseaux séparés (Terraform + libvirt)

Ce lab crée trois VM Ubuntu 24.04 (`web`, `app`, `db`) sur ta machine, réparties sur deux réseaux. `db` n'a pas accès à Internet, et `app` est la seule VM reliée aux deux réseaux.

![Architecture visée : seule app relie web à db](./images/chart-e5d4174522f91d70.png)

> **Le schéma montre la cible.** Les réseaux et les VM sont en place, mais pas encore le pare-feu : l'hôte peut aujourd'hui joindre `db` directement. Voir [Limites actuelles](#limites-actuelles).

| Fichier | À lire pour |
| --- | --- |
| `README.md` | reproduire le lab |
| [analyse.md](./analyse.md) | comprendre les choix d'architecture |
| [sujet.md](./sujet.md) | faire le lab soi-même à partir de l'énoncé |

## Prérequis

- Linux x86_64 avec KVM et libvirt, et un utilisateur autorisé à utiliser `qemu:///system`
- Terraform 1.17.0 ou plus récent
- Un pool de stockage libvirt actif (ici `default`)
- 4 Gio de RAM libres et jusqu'à 30 Gio de disque
- Les plages `10.10.1.0/24` et `10.10.2.0/24` libres sur ta machine

Vérifie l'accès à libvirt, le pool et les réseaux déjà utilisés :

```bash
terraform version
virsh -c qemu:///system pool-list --all
virsh -c qemu:///system net-list --all
ip -br addr
```

## Reproduire le lab

Toutes les commandes Terraform se lancent depuis `02-lab/`.

### 1. Télécharger et vérifier l'image Ubuntu

```bash
mkdir -p ~/images && cd ~/images
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
wget -O SHA256SUMS https://cloud-images.ubuntu.com/noble/current/SHA256SUMS
sha256sum -c SHA256SUMS --ignore-missing
```

La dernière commande doit afficher `OK` pour l'image.

### 2. Créer la clé SSH

Passe cette commande si la clé du lab 1 existe déjà.

```bash
ssh-keygen -t ed25519 -f ~/.ssh/tf_lab-ed25519 -C "tf-lab"
```

Charge ensuite la clé, nécessaire pour atteindre `db` en passant par `app` :

```bash
ssh-add ~/.ssh/tf_lab-ed25519
```

### 3. Préparer les variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Les valeurs conviennent telles quelles si tu as suivi les étapes 1 et 2. Sinon, adapte `image_path`, `pool_name` et `ssh_public_key_path`. Si tu changes une plage réseau, change aussi les adresses `ip` des VM.

### 4. Déployer

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

Sur une installation neuve, le plan doit annoncer `15 to add` : 2 réseaux, 1 image de base et 4 ressources pour chacune des 3 VM.

![Début du plan : création du réseau back](./images/01.png)

### 5. Se connecter

Attends environ une minute, le temps que les VM démarrent et que cloud-init crée les utilisateurs.

| VM | Commande |
| --- | --- |
| `web` | `ssh web-user@10.10.2.2` |
| `app` | `ssh app-user@10.10.2.3` |
| `db` | `ssh -J app-user@10.10.2.3 db-user@10.10.1.2` |

## Vérifier le résultat

**Depuis l'hôte**

```bash
virsh -c qemu:///system list                # l2-web, l2-app et l2-db sont actives
virsh -c qemu:///system net-list            # l2-front et l2-back sont actifs
virsh -c qemu:///system net-dumpxml l2-back # aucune balise <forward>
terraform plan                              # attendu : No changes
```

**Depuis les VM**

| Depuis | Commande | Résultat attendu |
| --- | --- | --- |
| chaque VM | `cloud-init status --wait` | `status: done` |
| chaque VM | `lsblk` | un disque `vda` de 10G |
| `app` | `ip -br addr` | `10.10.2.3` et `10.10.1.3` |
| `web` | `ping -c 2 1.1.1.1` | réponse |
| `web` | `nc -zvw3 10.10.1.2 22` | échec : `web` ne joint pas `db` |
| `app` | `nc -zvw3 10.10.1.2 22` | succès |
| `db` | `ip route` | aucune ligne `default` |
| `db` | `ping -c 2 1.1.1.1` | échec : pas d'Internet |

## Organisation du code

```
02-lab/
├── terraform.tf               # versions de Terraform et du provider
├── providers.tf               # connexion à libvirt
├── variables.tf               # variables du lab
├── terraform.tfvars.example   # valeurs à copier dans terraform.tfvars
├── locals.tf                  # liste de toutes les cartes réseau
├── main.tf                    # réseaux et image de base
├── vms.tf                     # appel du module, une fois par VM
├── output.tf                  # vide pour l'instant
└── modules/vm/                # disque, cloud-init et domaine d'une VM
```

Pour comprendre le code, lis dans l'ordre `terraform.tfvars.example`, `main.tf`, `locals.tf`, `vms.tf`, puis `modules/vm/main.tf`.

Pour ajouter une VM, ajoute une entrée dans `vms` avec une MAC et une IP uniques, sans toucher au module. Lis bien le plan avant d'appliquer : la réservation DHCP modifie aussi le réseau.

## Problèmes fréquents

| Symptôme | Cause probable | Solution |
| --- | --- | --- |
| `An attribute named "…" is not expected here` dans `terraform.tfvars` | la variable n'est pas déclarée | ajoute son bloc `variable` dans `variables.tf` |
| `Missing required provider` | le provider n'est pas installé | `terraform init` |
| `web` et `app` n'ont pas Internet | `ufw` bloque le trafic routé sur l'hôte | `sudo ufw route allow in on br-l2-front` |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | la VM a été recréée avec la même adresse | `ssh-keygen -R 10.10.2.2` (avec l'adresse concernée) |
| `Permission denied (publickey)` | cloud-init n'a pas fini, ou la clé n'est pas chargée | patiente, puis vérifie avec `ssh-add -l` |

## Limites actuelles

Ces points du sujet ne sont pas encore dans le code :

- **Pare-feu dans les VM** : `service_port` est transmis au module, mais aucune règle ne l'utilise.
- **Applications** : rien n'est installé. Les ports 80, 8080 et 3306 ne répondent donc pas.
- **Mises à jour de `db`** : le relais de paquets sur `app` n'est pas installé, donc `db` ne peut pas utiliser `apt`.
- **Sorties Terraform** : `output.tf` est vide, les adresses se lisent dans `terraform.tfvars`.
- **Validations** : une seule existe (512 Mio de RAM au minimum), le sujet en demande trois.
- **Scanner d'IaC** : aucun rapport n'est joint.

## Tout supprimer

```bash
terraform destroy
```

Cette commande supprime les VM, leurs disques et les deux réseaux. L'image téléchargée dans `~/images` est conservée.

## Références

- [Provider libvirt](https://registry.terraform.io/providers/dmacvicar/libvirt/latest/docs)
- [Modules Terraform](https://developer.hashicorp.com/terraform/language/modules)
- [Réseaux libvirt](https://libvirt.org/formatnetwork.html)
