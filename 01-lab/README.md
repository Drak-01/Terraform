# LAB - 1

- Scope - Identify the infrastructure for your project.
    - libvirt 
    - 

- Author - Badra Aliou Keita
- Initialize - Install the plugins Terraform needs to manage the infrastructure.
- Plan - Preview the changes Terraform will make to match your configuration.
- Apply - Make the planned changes.


# Organisation 

```bash
    ├── main.tf               # Configuration principale des ressources
    ├── outputs.tf            # Définition des valeurs de sortie
    ├── provider.tf           # Déclaration du provider et configuration du backend
    ├── terraform.tfvars      # Valeurs concrètes assignées aux variables
    ├── variables.tf          # Déclaration des variables utilisées
```

1. Vérification : il faut vérifier pour être sûre qu'elle communique bien avec libvirt

```bash
virsh -c qemu:///system list --all
virsh -c qemu:///system pool-list --all
virsh -c qemu:///system net-list --all
```

2.  Créer une paire de clé ssh qui sera utilise dans le programme.

ssh-keygen -t ed25519 -f ~/.ssh/tf_lab-ed25519 -C "tf-lab-1"

```bash
ssh-add ~/.ssh/tf_lab-ed25519
```
3. Squellete du depôt

initialise le git depôt , et ajoute le gitignore aussi 

4. Remplire le terraform.tf

## Etape 2: caracteristique des vms pour alimenté le fichier variables.tf

Information : 

- image de base : ~/images/ubuntu-24.04-cloudimg.img (qcow2, 3,5 Gio virtuels)
- Pool de stockage : default
- Plages IP occupées : 192.168.11.0/24 (Wi-Fi), 192.168.122.0/24 (libvirt default),
  10.0.2.0/24 et 192.168.56.0/24 (VirtualBox)
- URI libvirt : qemu:///system
- espace libre du pool : (à relever)
- RAM et CPU : 14 Gio dont 8,9 Gio disponibles, 8 CPU
- SSH key : ~/.ssh/tf_lab_ed25519.pub (à confirmer)
- Sous-réseau : 10.10.10.0/24
- Pont : un nom à choisir (pas virbr0 ni vboxnet0, 15 caractères maximum)

## VM - web 
- Nom : web
- RAM : 2048 Mio
- CPU : 2 vCPU
- user: vm-web
- network: 10.10.10.1/24
- storage : 18 Go

## VM - db
- Nom : db
- RAM : 1024 Mio
- CPU : 1 vCPU
- user: vm-db
- network : 10.10.10.2/24
- storage : 18 Go

## Ordre 

1. definr le terraform.tfvars
2. main : libvirt_network, libvirt_disk
, libvirt_domain

3. cloud-init : 
L'image Ubuntu que tu utilises est générique : elle n'a ni utilisateur configuré ni clé SSH. Au premier démarrage, le programme cloud-init cherche un petit disque de configuration (un ISO) et applique ce qu'il y trouve. Tu crées ce disque avec Terraform, un par VM, et chaque domaine l'attachera.

4. test

ssh -i ~/.ssh/tf_lab-ed25519 vm-web@10.10.10.96

pour stop vm : 

virsh -c qemu:///system list --all

# Reference 

[libvirt](https://registry.terraform.io/providers/dmacvicar/libvirt/latest/docs)




