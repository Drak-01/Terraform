# Lab 2 : plan des VM et des réseaux

26 déc. 2026 · @me

`app` a une carte sur chaque réseau : c’est la seule VM qui peut joindre `db`. `web` est exposée et ne voit que `app`.

## Architecture

![Diagram: Seule app relie web à db (réseaux du lab 2 · 3 VM, ports autorisés)](./images/chart-e5d4174522f91d70.png)

+ Réseau front · 10.10.2.0/24 · sort sur Internet (NAT)
  + web · 10.10.2.2
+ Réseau back · 10.10.1.0/24 · isolé, pas d’Internet
  + db · 10.10.1.2
+ Hôte (ta machine)
+ app (highlighted) · 10.10.2.3 · 10.10.1.3
+ bloqué
+ Hôte (ta machine) → web: 22, 80
+ Hôte (ta machine) → app: 22
+ web → app: 8080
+ app → db: 3306 · 22
+ db → app: 3142

Chaque flèche part de la machine qui ouvre la connexion et porte les ports autorisés.

## Machines virtuelles

| VM | RAM | vCPU | Disque | Utilisateur | Adresse sur front | Adresse sur back |
| --- | --- | --- | --- | --- | --- | --- |
| `web` | 2048 Mio | 2 | 10 Gio | `web-user` | 10.10.2.2 | aucune |
| `app` | 1024 Mio | 1 | 10 Gio | `app-user` | 10.10.2.3 | 10.10.1.3 |
| `db` | 1024 Mio | 1 | 10 Gio | `db-user` | aucune | 10.10.1.2 |

Le total atteint 4 Gio de RAM et 30 Gio de disque au maximum.

- **Adresses fixes.** Le pare-feu de `db` doit reconnaître `app` à son adresse. Une réservation DHCP (adresse liée à la carte réseau) la garantit.
- **Deux cartes sur `app`.** Sa configuration réseau cloud-init doit déclarer les deux, sinon seule la première risque d’être activée.
- **Noms dans libvirt.** Le préfixe `l2-` (`l2-web`, `l2-app`, `l2-db`) évite tout conflit avec le lab 1.

## Réseaux

| Réseau | Plage | Adresse de l’hôte | Pont | Accès Internet |
| --- | --- | --- | --- | --- |
| `front` | 10.10.2.0/24 | 10.10.2.1 | `br-l2-front` | oui, par NAT |
| `back` | 10.10.1.0/24 | 10.10.1.1 | `br-l2-back` | non, réseau isolé |

L’hôte garde une adresse sur `back` : l’isolation coupe Internet, pas l’hôte. Son pare-feu `ufw` refuse le trafic routé et peut bloquer la sortie de `front` vers Internet.

## Matrice de connectivité

La ligne ouvre la connexion, la colonne la reçoit. Les réponses passent sans règle supplémentaire.

| De ↓ vers → | web | app | db | Internet |
| --- | --- | --- | --- | --- |
| **hôte** | 22, 80 | 22 | non | oui |
| **web** | — | 8080 | non | oui |
| **app** | non | — | 3306, 22 | oui |
| **db** | non | 3142 | — | non |

Le port 22 de `app` vers `db` sert à administrer `db` : l’hôte passe par `app` comme rebond.

```bash
ssh-add ~/.ssh/tf_lab-ed25519
ssh -J app-user@10.10.2.3 db-user@10.10.1.2
```

La clé privée reste sur l’hôte, `app` ne fait que relayer.

### Ce qui garantit chaque « non »

| Connexion interdite | Ce qui la bloque |
| --- | --- |
| hôte → db | Le pare-feu de `db`, qui n’accepte que 10.10.1.3 |
| web → db | `web` n’a pas de carte sur `back`, et libvirt ne route pas vers un réseau isolé |
| app → web | Le pare-feu de la VM qui reçoit |
| db → web, db → Internet | `back` n’a ni NAT ni route vers l’extérieur |

## Interface du module `vm`

Le module crée une VM à la fois. Il reçoit dix entrées et ne contient aucune valeur propre à une VM.

| Entrée | Type | Valeur pour `app` | Sert à |
| --- | --- | --- | --- |
| `name` | string | `l2-app` | nommer la VM et ses disques |
| `memory_mib` | number | 1024 | fixer la RAM |
| `vcpu` | number | 1 | fixer le nombre de processeurs |
| `disk_size_gib` | number | 10 | fixer la taille de l’overlay |
| `user` | string | `app-user` | créer le compte par cloud-init |
| `ssh_public_key` | string | contenu du fichier `.pub` | autoriser la connexion SSH |
| `base_volume_path` | string | chemin du socle Ubuntu | servir de base à l’overlay |
| `pool_name` | string | `default` | choisir où créer les volumes |
| `service_port` | number | 8080 | ouvrir le port dans le pare-feu |
| `interfaces` | list(object) | deux cartes | brancher la VM aux réseaux |

Il renvoie trois sorties : `name`, `domain_id` et `ips` (une adresse par réseau).

### Cartes réseau

Chaque élément de `interfaces` décrit une carte : son réseau, son adresse MAC et son adresse IP.

| VM | `network` | `mac` | `ip` |
| --- | --- | --- | --- |
| `web` | front | 52:54:00:02:00:02 | 10.10.2.2 |
| `app` | front | 52:54:00:02:00:03 | 10.10.2.3 |
| `app` | back | 52:54:00:01:00:03 | 10.10.1.3 |
| `db` | back | 52:54:00:01:00:02 | 10.10.1.2 |

La MAC suit l’adresse IP : le 4e octet donne le réseau, le dernier donne la machine.

### Module ou racine

| Ressource | Place | Raison |
| --- | --- | --- |
| Réseaux `front` et `back` | racine | partagés par toutes les VM |
| Socle Ubuntu | racine | une seule image pour toutes les VM |
| Overlay | module | un par VM |
| Disque cloud-init | module | un par VM |
| Volume ISO cloud-init | module | un par VM |
| Domaine | module | un par VM |

## Paquets et mises à jour de db

`db` installe ses paquets par un relais sur `app` (apt-cacher-ng, port 3142) : elle reste isolée d’Internet en permanence.

| Option pour `db` | Effet sur la matrice | Limite |
| --- | --- | --- |
| Relais de paquets sur `app` (apt-cacher-ng) | db → app : 3142 | `app` doit être prête avant `db` |
| Image préparée à l’avance | aucun | à refaire à chaque mise à jour |
| NAT temporaire sur `back` | db → Internet : oui, un moment | l’isolation est rompue pendant l’installation |

Les trois VM partagent la même clé SSH pour aller plus vite. Dans un vrai environnement, chaque rôle a la sienne.