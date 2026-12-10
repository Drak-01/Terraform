# Préparer le KVM 

Installer libvirt et autoriser votre utilisateur
Les trois paquets installent l'émulateur QEMU, le service libvirt et le client virsh. La commande usermod ajoute votre compte au groupe libvirt, celui qui donne accès à la connexion système de libvirt sans sudo.

```bash
sudo apt update
sudo apt install -y qemu-system-x86 libvirt-daemon-system libvirt-clients
sudo usermod -aG libvirt "$USER"
```

vérifier le connexion : 

```bash
virsh -c qemu:///system pool-list --all
virsh -c qemu:///system net-list --all
```

## Créer le pool et démarrer le réseau
Le pool default pointe vers /var/lib/libvirt/images, où le provider range le disque de la VM. Les quatre commandes le définissent, créent le dossier, le démarrent et le lancent à chaque démarrage de la machine. Si pool-list en montre déjà un nommé default, passez cette étape. Le réseau default existe déjà : il reste à le démarrer, puis à le lancer lui aussi au démarrage.

```bash
virsh -c qemu:///system pool-define-as default dir --target /var/lib/libvirt/images
virsh -c qemu:///system pool-build default
virsh -c qemu:///system pool-start default
virsh -c qemu:///system pool-autostart default
virsh -c qemu:///system net-start default
virsh -c qemu:///system net-autostart default
```


