# Lab 2 : analyse et choix d'architecture

Ce document explique pourquoi le lab est construit ainsi. Pour le déployer, suis le [README](./README.md).

Les parties marquées **prévu** sont conçues, mais pas encore codées.

## 1. Architecture

![Architecture visée : seule app relie web à db](./images/chart-e5d4174522f91d70.png)

Chaque flèche part de la machine qui ouvre la connexion et porte les ports autorisés. Le schéma montre la cible, pare-feu compris (**prévu**).

- `web` est la VM exposée. Elle n'est que sur `front`.
- `app` a une carte sur chaque réseau : c'est la seule VM qui peut joindre `db`.
- `db` n'est que sur `back`, sans accès à Internet.

## 2. Réseaux

| Réseau | Plage | Adresse de l'hôte | Pont | Accès à Internet |
| --- | --- | --- | --- | --- |
| `front` | 10.10.2.0/24 | 10.10.2.1 | `br-l2-front` | oui, par NAT |
| `back` | 10.10.1.0/24 | 10.10.1.1 | `br-l2-back` | non, réseau isolé |

- **Plages.** Le sujet propose `10.20.x.0/24`. Le lab utilise `10.10.1.0/24` et `10.10.2.0/24`, qui ne chevauchent ni le lab 1 (`10.10.10.0/24`) ni le réseau libvirt par défaut (`192.168.122.0/24`).
- **Isolation.** Un réseau libvirt sans bloc `forward` n'est pas routé vers l'extérieur. Le code l'obtient avec `nat = false`.
- **Limite de l'isolation.** L'hôte garde une adresse sur `back` : il peut donc joindre `db` tant que le pare-feu de `db` n'existe pas.

## 3. Machines virtuelles

| VM | RAM | vCPU | Disque | Utilisateur | Port prévu |
| --- | --- | --- | --- | --- | --- |
| `web` | 2048 Mio | 2 | 10 Gio | `web-user` | 80 |
| `app` | 1024 Mio | 1 | 10 Gio | `app-user` | 8080 |
| `db` | 1024 Mio | 1 | 10 Gio | `db-user` | 3306 |

Le total atteint 4 Gio de RAM et 30 Gio de disque au maximum.

### Cartes réseau

| VM | Réseau | MAC | IP |
| --- | --- | --- | --- |
| `web` | front | 52:54:00:02:00:02 | 10.10.2.2 |
| `app` | front | 52:54:00:02:00:03 | 10.10.2.3 |
| `app` | back | 52:54:00:01:00:03 | 10.10.1.3 |
| `db` | back | 52:54:00:01:00:02 | 10.10.1.2 |

La MAC suit l'adresse IP : le 4e octet donne le réseau, le dernier donne la machine.

### Choix

- **Adresses fixes.** Le pare-feu de `db` devra reconnaître `app` à son adresse. Une réservation DHCP, liée à la MAC, la garantit. Ces adresses sont hors de la plage dynamique (`.10` à `.200`).
- **Deux cartes sur `app`.** La configuration réseau de cloud-init déclare chaque carte par sa MAC. Sinon, seule la première risque d'être activée.
- **Préfixe `l2-`.** Les noms `l2-web`, `l2-app` et `l2-db` évitent tout conflit avec le lab 1.
- **Clé SSH unique.** Les trois VM partagent la même clé pour simplifier le lab. Dans un vrai environnement, chaque rôle a la sienne.

## 4. Organisation du code

Ce qui est partagé reste à la racine, ce qui existe une fois par VM va dans le module.

| Ressource | Place | Raison |
| --- | --- | --- |
| Réseaux `front` et `back` | racine | partagés par toutes les VM |
| Image Ubuntu de base | racine | une seule pour toutes les VM |
| Disque système (overlay) | module | un par VM |
| Configuration cloud-init | module | une par VM |
| Volume ISO cloud-init | module | un par VM |
| Domaine (la VM) | module | un par VM |

L'overlay ne stocke que les différences avec l'image de base : les trois VM partagent la même image sans la copier.

### Interface du module `vm`

| Entrée | Type | Valeur pour `app` | Rôle |
| --- | --- | --- | --- |
| `name` | string | `l2-app` | nommer la VM et ses disques |
| `memory_mib` | number | 1024 | fixer la RAM |
| `vcpu` | number | 1 | fixer le nombre de processeurs |
| `disk_size_gib` | number | 10 | fixer la taille du disque |
| `user` | string | `app-user` | créer le compte par cloud-init |
| `ssh_public_key` | string | contenu du fichier `.pub` | autoriser la connexion SSH |
| `base_volume_path` | string | chemin de l'image de base | servir de base à l'overlay |
| `pool_name` | string | `default` | choisir où créer les volumes |
| `service_port` | number | 8080 | ouvrir le port dans le pare-feu (**prévu**, inutilisé) |
| `interfaces` | list(object) | deux cartes | brancher la VM aux réseaux |

Le module renvoie `name`, `domain_id` et `ips` (une adresse par réseau).

## 5. Connectivité

La ligne ouvre la connexion, la colonne la reçoit.

### Aujourd'hui, sans pare-feu dans les VM

Ce tableau est déduit du code. Les commandes du [README](./README.md#vérifier-le-résultat) permettent d'en vérifier l'essentiel.

| De ↓ vers → | web | app | db | Internet |
| --- | --- | --- | --- | --- |
| **hôte** | oui | oui | **oui** | oui |
| **web** | — | oui | non | oui |
| **app** | **oui** | — | oui | oui |
| **db** | non | oui | — | non |

« Oui » signifie qu'aucun port n'est filtré. Seul SSH répond, car aucune application n'est installée.

### Cible, avec pare-feu (**prévu**)

| De ↓ vers → | web | app | db | Internet |
| --- | --- | --- | --- | --- |
| **hôte** | 22, 80 | 22 | non | oui |
| **web** | — | 8080 | non | oui |
| **app** | non | — | 3306, 22 | oui |
| **db** | non | 3142 | — | non |

Le port 22 de `app` vers `db` sert à administrer `db` : l'hôte passe par `app` comme rebond (`ssh -J`). La clé privée reste sur l'hôte.

### Ce qui garantit chaque « non »

| Connexion interdite | Ce qui la bloque | État |
| --- | --- | --- |
| web → db | `web` n'a pas de carte sur `back`, et libvirt ne route pas vers un réseau isolé | en place |
| db → web, db → Internet | `back` n'a ni NAT ni route vers l'extérieur | en place |
| hôte → db | le pare-feu de `db`, qui n'accepte que 10.10.1.3 | **prévu** |
| app → web | le pare-feu de `web` | **prévu** |

## 6. Paquets et mises à jour de `db` (**prévu**)

Sans Internet, `db` ne peut pas installer de paquets. Trois solutions ont été comparées :

| Option | Effet sur la connectivité | Limite |
| --- | --- | --- |
| **Relais sur `app` (apt-cacher-ng), retenu** | db → app : 3142 | `app` doit être prête avant `db` |
| Image préparée à l'avance | aucun | à refaire à chaque mise à jour |
| NAT temporaire sur `back` | db → Internet, un moment | l'isolation est rompue pendant l'installation |

Le relais est retenu parce que `db` reste isolée d'Internet en permanence.
