# Lab 3 : une petite usine à VPS sécurisés (Terraform + Ansible + libvirt)

## Contexte

Le lab 2 a construit trois VM sur deux réseaux séparés, avec un module réutilisable et un pare-feu dans chaque VM. Ce lab 3 change d'échelle : il ne s'agit plus de créer **une** infrastructure, mais de **livrer des serveurs à la demande**, toujours de la même façon.

**Le scénario.** Deux clients fictifs, `alpha` et `beta`, commandent chacun un VPS (un serveur virtuel privé). Pour livrer un client, tu ajoutes un fichier et tu lances une commande. Son serveur est alors créé, isolé, durci, contrôlé et sauvegardé.

Tu vas le faire **toi-même, étape par étape**. Ce document décrit l'objectif à atteindre, pas la solution.

## Objectifs d'apprentissage

- Piloter Terraform par des **fichiers de données**, un par client.
- **Assembler plusieurs modules** simples au lieu d'un seul gros module.
- Isoler des clients qui partagent la même machine physique, et **le prouver**.
- Configurer des serveurs avec **Ansible**, puis repérer et corriger une dérive.
- **Mesurer** la sécurité d'un serveur avant et après durcissement.
- Sauvegarder, et surtout **restaurer**.
- Contrôler le code automatiquement avant chaque déploiement.

## Les trois couches

C'est l'idée centrale du lab. Chaque couche doit pouvoir changer sans casser les autres.

| Couche | Contenu | Outil | Réutilisable sur |
|---|---|---|---|
| 1. Clients | un fichier par client | YAML | n'importe quel hébergement |
| 2. Sécurité | utilisateurs, SSH, pare-feu, mises à jour, sauvegarde | Ansible | n'importe quel serveur Ubuntu |
| 3. Machines | réseaux, disques, VM | Terraform | libvirt aujourd'hui ; à réécrire pour Proxmox ou un cloud |

**Le test d'une bonne séparation :** un rôle Ansible ne doit jamais contenir le mot « libvirt ».

## Qui fait quoi

| Moment | Outil | Rôle |
|---|---|---|
| Création | Terraform | construire le réseau, le disque et la VM |
| Premier démarrage | cloud-init | le strict minimum : compte administrateur, clé SSH, réseau, SSH ouvert au seul administrateur |
| Ensuite, autant de fois que nécessaire | Ansible | tout le reste, et la correction des écarts |

Un VPS doit **naître fermé** : il ne doit exister aucun moment où il tourne sans pare-feu.

## Prérequis

- Lab 2 terminé : matrice de connectivité prouvée, code commité et poussé.
- Une VM d'un réseau NAT **sort bien sur Internet**. Teste-le avant de commencer (`curl -I https://archive.ubuntu.com` depuis `web`), car Ansible devra installer des paquets.
- Ansible et `ansible-lint` installés sur l'hôte.
- Trivy et gitleaks installés sur l'hôte.
- Environ 3 Gio de RAM et 30 Gio de disque au maximum pour les deux clients (`alpha` en offre S, `beta` en offre M). Compte 1 Gio de RAM et 10 Gio de disque de plus pendant le test avec `gamma`, en offre S.
- Lab 2 détruit **après** l'étape 1, pour libérer la RAM.

## Architecture visée

```
                      Internet
                         │ NAT
        ┌────────────────┴────────────────┐
        │      hôte (administrateur)      │
        │   Terraform, Ansible, contrôles │
        └───────┬─────────────────┬───────┘
                │                 │
       réseau l3-alpha      réseau l3-beta
        10.30.1.0/24         10.30.2.0/24
                │                 │
          VPS l3-alpha      VPS l3-beta
           10.30.1.10        10.30.2.10
                │                 │
                └────── ✗ ────────┘
                 aucun passage possible
```

## Cahier des charges

### Offres et clients

1. Trois offres, décrites à **un seul endroit** du code :

| Offre | vCPU | RAM | Disque |
|---|---|---|---|
| S | 1 | 1024 Mio | 10 Gio |
| M | 2 | 2048 Mio | 20 Gio |
| L | 2 | 4096 Mio | 40 Gio |

2. Un client = un fichier dans `clients/`. Le nom du fichier est le nom du client. Exemple, `clients/alpha.yaml` :

```yaml
id: 1
offre: S
cle_ssh: "ssh-ed25519 AAAA... alpha"
ports: [80]
```

3. Le réseau, l'adresse IP et l'adresse MAC sont **calculés à partir de `id`**. Personne ne les saisit.
4. Terraform refuse, avec un message clair : une offre inconnue, un `id` hors limites ou en double, un nom de client trop long, une clé SSH mal formée.

### Terraform

1. Deux modules simples, `network` et `vm`, **assemblés à la racine**. Aucun module n'en appelle un autre.
2. Le module `vm` est celui du lab 2, déplacé dans un dossier commun. Il n'en existe **qu'une seule copie** pour les deux labs.
3. Une `validation` refuse toute VM sans règle de pare-feu pour SSH.
4. Une sortie fournit à Ansible la liste des serveurs, leurs adresses et leurs ports.

### Isolation

1. Un réseau par client.
2. Aucun trafic entre `alpha` et `beta`, **dans les deux sens**.
3. Un VPS ne joint aucun service de l'hôte, sauf le DNS et le DHCP dont il a besoin.

### Ansible

1. L'inventaire vient de Terraform. Il n'est jamais écrit à la main.
2. Un rôle par sujet : `base`, `pare_feu`, `audit`, `sauvegarde`.
3. Un deuxième passage sans modification affiche `changed=0` : on dit que la configuration est **idempotente**.
4. La vérification des clés d'hôte SSH reste active. Le lab utilise son propre fichier `known_hosts`.
5. Aucun secret en clair dans le dépôt.

### Durcissement minimal

- Connexion par clé uniquement, `root` interdit en SSH.
- Entrées refusées par défaut. SSH accepté depuis l'administrateur, et seuls les ports déclarés par le client sont ouverts.
- Mises à jour de sécurité automatiques, avec une règle claire pour les redémarrages.
- Journaux conservés, avec une taille maximale.

### Accès de secours

Au lab 2, une règle fausse t'a enfermé hors de `app`. Ici, il faut un moyen de **reprendre la main sans SSH et sans recréer la VM**.

### Sauvegarde

1. Une sauvegarde chiffrée par client, stockée **ailleurs que sur son VPS**.
2. Un client ne peut ni lire ni effacer la sauvegarde d'un autre.
3. Une restauration réellement effectuée et chronométrée.

## Questions à trancher avant de coder

Réponds par écrit, en une ou deux phrases. Il n'y a pas toujours une seule bonne réponse.

1. Un nom de pont Linux ne dépasse pas 15 caractères. Avec le préfixe `br-l3-`, combien en reste-t-il pour le nom du client ?
2. Un fichier YAML n'a pas de type, contrairement à une variable Terraform. **Où** vérifier son contenu ?
3. Tous les mots de passe sont verrouillés. Une console suffit-elle comme accès de secours ? Sinon, que faut-il en plus ?
4. Où stocker les sauvegardes ?

| Option | Avantage | Risque |
|---|---|---|
| Le VPS **envoie** sa sauvegarde | simple à programmer | un VPS piraté possède un accès au stockage |
| L'administrateur **vient la chercher** | le VPS ne connaît pas le stockage | l'administrateur doit être allumé et joindre tous les VPS |

5. Que devient le VPS d'un client si on supprime son fichier par erreur ?
6. L'administrateur garde-t-il un accès au serveur après la livraison ? Que dis-tu au client ?

## Structure attendue du dépôt

```
terraform/
├── modules/                     # commun à tous les labs
│   ├── network/
│   └── vm/                      # déplacé depuis 02-lab
├── 02-lab/
└── 03-lab/
    ├── clients/
    │   ├── alpha.yaml
    │   └── beta.yaml
    ├── infra/                   # Terraform
    │   ├── locals.tf            # lecture des clients, offres, calculs
    │   ├── main.tf
    │   ├── outputs.tf
    │   ├── providers.tf
    │   ├── terraform.tf
    │   ├── variables.tf
    │   └── terraform.tfvars.example
    ├── config/                  # Ansible
    │   ├── ansible.cfg
    │   ├── requirements.yml
    │   ├── site.yml
    │   ├── group_vars/
    │   └── roles/
    │       ├── base/
    │       ├── pare_feu/
    │       ├── audit/
    │       └── sauvegarde/
    ├── scripts/
    │   ├── verifier.sh          # contrôles, sans rien déployer
    │   └── livrer.sh            # livraison complète
    ├── rapports/                # preuves et mesures
    └── README.md
```

## Étapes proposées

### 1. Préparer le terrain

Déplace le module `vm` dans `modules/`, alors que le lab 2 tourne encore. Corrige son chemin dans le lab 2, puis relance `terraform init`.

**Terminé quand** `terraform plan` dans `02-lab/` répond toujours « No changes ». Tu peux ensuite détruire le lab 2.

### 2. Lire les clients

Transforme les fichiers YAML en une table utilisable par `for_each`, sans créer de ressource. Observe le résultat dans `terraform console`.

**Terminé quand** la console affiche, pour chaque client, son offre, son réseau et son adresse calculée.

### 3. Créer un client, puis deux

Assemble `network` et `vm` pour `alpha` seulement. Ajoute `beta` ensuite, **uniquement avec un fichier**.

**Terminé quand** l'ajout de `beta` ne modifie aucune ressource de `alpha` dans le `plan`.

### 4. Prouver l'isolation

Remplis la matrice de connectivité ci-dessous, avant toute configuration Ansible.

**Terminé quand** chaque « non » a sa commande et son résultat.

### 5. Découvrir Ansible

Fabrique l'inventaire à partir des sorties de Terraform, puis joins les deux serveurs avec le module `ping` d'Ansible. Écris ensuite le rôle `base`, le plus simple possible.

**Terminé quand** le deuxième passage affiche `changed=0`.

### 6. Durcir et mesurer

Lance un audit Lynis **avant** le durcissement et garde le rapport. Écris le rôle `pare_feu`, complète `base`, puis relance l'audit.

**Terminé quand** tu sais expliquer trois points corrigés et un point que tu as choisi de ne pas corriger.

### 7. Préparer l'accès de secours

Bloque volontairement SSH sur `alpha`, puis reprends la main.

**Terminé quand** `alpha` est réparé sans avoir été recréé, avec la procédure écrite.

### 8. Sauvegarder et restaurer

Mets en place la sauvegarde, efface un fichier, puis restaure-le. Recommence avec un VPS entièrement détruit.

**Terminé quand** le fichier restauré est identique à l'original (même empreinte SHA-256) et que la durée est notée.

### 9. Automatiser

Écris `verifier.sh`, puis `livrer.sh`. Fais tourner les mêmes contrôles sur GitHub Actions à chaque commit.

**Terminé quand** un commit contenant une fausse clé privée est refusé, dans une branche de test.

## Livraison d'un client

`livrer.sh` enchaîne ces actions et s'arrête à la première erreur :

1. contrôler le code ;
2. afficher le `plan` et **attendre ta validation** ;
3. créer l'infrastructure ;
4. attendre que le serveur réponde ;
5. appliquer la configuration Ansible ;
6. tester les ports et l'isolation ;
7. enregistrer un rapport dans `rapports/`.

La validation humaine de l'étape 2 est volontaire : c'est elle qui empêche de supprimer un client par erreur.

## Matrice de connectivité attendue

La ligne ouvre la connexion, la colonne la reçoit.

| De ↓ vers → | VPS alpha | VPS beta | Hôte | Internet |
|---|---|---|---|---|
| **administrateur (hôte)** | 22 et ports déclarés | 22 et ports déclarés | — | oui |
| **alpha** | — | **non** | DNS et DHCP seulement | oui |
| **beta** | **non** | — | DNS et DHCP seulement | oui |

Teste `alpha` vers `beta` **et** `beta` vers `alpha`. Dans d'anciennes versions de libvirt, un réseau créé plus tard pouvait joindre un réseau créé avant lui : un seul sens ne prouve donc rien.

## Vérifications (checklist de fin de lab)

- [ ] `verifier.sh` passe sans erreur.
- [ ] `terraform plan` après un `apply` affiche « No changes ».
- [ ] Un deuxième passage d'Ansible affiche `changed=0`.
- [ ] La matrice est prouvée, dans les deux sens.
- [ ] Un nouveau client `gamma` est livré avec un fichier et une commande. Durée notée : ____
- [ ] La suppression de `gamma` ne touche ni `alpha` ni `beta`.
- [ ] Une dérive créée à la main (`ufw disable`) est détectée, puis corrigée par Ansible.
- [ ] L'accès de secours a été utilisé au moins une fois.
- [ ] Un fichier et un VPS complet ont été restaurés. Durées notées : ____ et ____
- [ ] Les rapports Lynis avant et après sont enregistrés et commentés.
- [ ] Aucun secret, aucun état Terraform ni aucune clé privée dans le dépôt.

## Manipulations à réaliser

1. Donne le même `id` à deux clients. À quel moment l'erreur apparaît-elle ?
2. Fais passer `alpha` de l'offre S à l'offre M. Que devient son disque ? Ses données sont-elles conservées ?
3. Renomme `alpha.yaml` en `alfa.yaml` et lis le `plan` **sans l'appliquer**. Que se passerait-il pour le client ?
4. Désactive le pare-feu à la main, puis lance `terraform plan` et Ansible en mode vérification. Lequel des deux voit le problème, et pourquoi ?
5. Éteins `beta` pendant un passage d'Ansible. `alpha` est-il quand même configuré ?

## Pièges à anticiper

- **Supprimer ou renommer un fichier client détruit son VPS.** Lis toujours la ligne `to destroy` du `plan`.
- **Un pare-feu activé sans règle SSH t'enferme dehors**, comme avec les `???` du lab 2.
- **cloud-init ne s'exécute qu'une fois.** Tout ce qui doit évoluer appartient à Ansible.
- **Un serveur qui répond n'est pas forcément prêt.** Attends la fin de cloud-init avant de lancer Ansible.
- **`command` et `shell` dans Ansible** ne savent pas si le travail est déjà fait. Préfère un module dédié.
- **Le pare-feu de l'hôte** peut bloquer la sortie des VM vers Internet, ou au contraire laisser un port ouvert vers l'hôte.
- **L'indice Lynis n'est pas un pourcentage de sécurité.** Il sert à comparer un même serveur avant et après.
- **Trivy a surtout des contrôles pour les grands clouds.** Un rapport vide sur du code libvirt ne prouve pas que le code est sûr.
- **Une sauvegarde jamais restaurée** n'est pas une sauvegarde.

## Limites connues

Ce lab valide une base technique. Il ne suffit pas pour ouvrir un service à de vrais clients :

- pas d'adresses IP publiques ;
- une seule machine physique, donc aucune continuité en cas de panne ;
- un seul état Terraform pour tous les clients : une erreur peut tous les toucher ;
- ni supervision, ni facturation, ni support.

Les fichiers de `clients/` sont fictifs. Avec de vrais clients, ils iraient dans un dépôt privé.

## Bonus

- Sépare l'état Terraform par client et compare les avantages.
- Écris des tests avec `terraform test` sur les données invalides.
- Teste tes rôles Ansible avec Molecule.
- Ajoute une supervision simple : disque plein, serveur éteint, sauvegarde trop ancienne.
- Remplace le module `vm` par une version Proxmox, **sans toucher** aux clients ni aux rôles.

## Rendu

- Le dépôt, avec un historique de commits lisible.
- La matrice de connectivité remplie, avec les preuves.
- Les rapports Lynis avant et après, commentés.
- La procédure de secours et la procédure de restauration, écrites pour quelqu'un qui ne connaît pas le lab.
- Les réponses aux questions et aux manipulations, dans la section « Notes ».

## Notes

_À remplir pendant le lab._

## Références

- [Composition de modules Terraform](https://developer.hashicorp.com/terraform/language/modules/develop/composition)
- [Fonction `fileset`](https://developer.hashicorp.com/terraform/language/functions/fileset)
- [Fonction `yamldecode`](https://developer.hashicorp.com/terraform/language/functions/yamldecode)
- [Organisation d'un projet Ansible](https://docs.ansible.com/ansible/latest/tips_tricks/sample_setup.html)
- [Mode vérification et mode diff d'Ansible](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_checkmode.html)
- [Pare-feu et filtrage réseau dans libvirt](https://libvirt.org/firewall.html)
- [Indice de durcissement Lynis](https://linux-audit.com/lynis/lynis-hardening-index/)
- [Documentation de restic (sauvegarde chiffrée)](https://restic.readthedocs.io/)
- [Analyse de Terraform avec Trivy](https://trivy.dev/docs/dev/guide/coverage/iac/terraform/)