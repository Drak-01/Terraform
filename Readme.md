# Apprendre Terraform en pratiquant : VPC + EC2 simulés avec LocalStack

Projet d'apprentissage pour découvrir **Terraform** en construisant une petite infrastructure AWS (réseau + serveurs), **sans compte AWS payant** : tout est simulé en local avec **LocalStack**.

---

## 1. Objectifs

- Comprendre le cycle de travail Terraform : `init` → `plan` → `apply` → `destroy`.
- Utiliser des **modules** du Terraform Registry (VPC, EC2) au lieu de tout écrire à la main.
- Configurer un **provider** AWS pointant vers un simulateur.
- Savoir lire et résoudre les erreurs courantes (identifiants, endpoints, AMI).
- Garder une trace de ce qu'on apprend, exercice après exercice.

## 2. Ce qui est déployé

| Ressource | Rôle |
|---|---|
| VPC | Réseau privé virtuel |
| 2 sous-réseaux publics + 2 privés | Répartis sur 2 zones de disponibilité |
| Internet Gateway | Accès Internet des sous-réseaux publics |
| 2 NAT Gateways + 2 Elastic IP | Sortie Internet des sous-réseaux privés |
| VPN Gateway | Passerelle VPN du VPC |
| Tables de routage + associations | Aiguillage du trafic |
| 2 instances EC2 (`t3.micro`) | Serveurs, créés avec `count` dans les sous-réseaux privés |

```mermaid
flowchart TB
    Internet((Internet)) --> IGW[Internet Gateway]
    subgraph VPC
        IGW --> PUB[Sous-réseaux publics x2]
        PUB --> NAT[NAT Gateways x2]
        NAT --> PRIV[Sous-réseaux privés x2]
        PRIV --> EC2[Instances EC2 x2]
    end
```

> Les modules utilisés sont `terraform-aws-modules/vpc/aws` et `terraform-aws-modules/ec2-instance/aws`.
> Les fichiers téléchargés dans `.terraform/modules/` ne se modifient pas : `terraform init` les réécrit.

## 3. Prérequis

- [Docker](https://docs.docker.com/get-docker/)
- [Terraform](https://developer.hashicorp.com/terraform/install)
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) (pour vérifier ce que LocalStack contient)
- Un compte gratuit LocalStack et son **token** (https://app.localstack.cloud)

## 4. Structure du projet

```
.
├── main.tf            # provider, modules VPC et EC2
├── variables.tf       # variables d'entrée
├── outputs.tf         # valeurs de sortie
├── terraform.tfvars   # valeurs des variables (sans secret)
├── .gitignore
└── README.md
```

## 5. Démarrage rapide

### 5.1 Lancer LocalStack (terminal 1, à laisser ouvert)

```bash
export LOCALSTACK_AUTH_TOKEN="ls-zEtoyayi-7125-xUPU-PiGo-LODIzefO610b"

docker run --rm -it -p 4566:4566 \
  -e LOCALSTACK_AUTH_TOKEN=$LOCALSTACK_AUTH_TOKEN \
  -e EC2_VM_MANAGER=mock \
  localstack/localstack
```

> `EC2_VM_MANAGER=mock` : les instances EC2 sont simulées en mémoire. Sans cette option, LocalStack peut tenter d'utiliser Docker pour EC2 et échouer avec `Docker not available`.
> Avec `--rm`, arrêter le conteneur (`Ctrl+C`) efface toutes les ressources simulées.

### 5.2 Configurer le provider (`main.tf`)

```hcl
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    ec2 = "http://localhost:4566"
    ssm = "http://localhost:4566"
    s3  = "http://localhost:4566"
    iam = "http://localhost:4566"
    sts = "http://localhost:4566"
  }
}
```

> Chaque service utilisé doit avoir son endpoint, sinon l'appel part vers le vrai AWS avec de faux identifiants.
> Avec LocalStack, `test` / `test` suffit comme clé. Ne mettez **jamais** de vraies clés AWS dans le code.

### 5.3 Variables d'environnement pour l'AWS CLI (terminal 2)

```bash
export AWS_ACCESS_KEY_ID="test"
export AWS_SECRET_ACCESS_KEY="test"
export AWS_DEFAULT_REGION="us-east-1"
```

### 5.4 Choisir une AMI valide

Une **AMI** (*Amazon Machine Image*) est le modèle (système d'exploitation) à partir duquel une instance EC2 est créée. Les vraies AMI d'AWS n'existent pas dans LocalStack : il faut utiliser un identifiant qu'il connaît.

```bash
aws --endpoint-url=http://localhost:4566 ec2 describe-images \
  --query 'Images[].[ImageId,Name]' --output table
```

Copiez un identifiant `ami-...` et utilisez-le dans le module EC2 :

```hcl
module "ec2_instances" {
  source = "terraform-aws-modules/ec2-instance/aws"
  count  = 2

  name          = "my-ec2-cluster-${count.index}"
  ami           = "ami-XXXXXXXX"   # remplacer par un ID valide
  instance_type = "t3.micro"
  # ...
}
```

> Le module peut aussi lire l'AMI via un paramètre SSM (`aws_ssm_parameter`). Dans ce cas, créez ou écrasez le paramètre dans LocalStack :
>
> ```bash
> aws --endpoint-url=http://localhost:4566 ssm put-parameter \
>   --name "/aws/service/ami-amazon-linux-latest/amzn2-ami-hvm-x86_64-gp2" \
>   --type String --value "ami-XXXXXXXX" --overwrite
> ```

### 5.5 Déployer

```bash
terraform init      # télécharge le provider et les modules
terraform plan      # affiche ce qui va être créé
terraform apply     # crée les ressources (taper "yes")
```

### 5.6 Nettoyer

```bash
terraform destroy                   # avec confirmation
terraform destroy -auto-approve     # sans confirmation
```

Si `destroy` se bloque : arrêtez LocalStack (`Ctrl+C`), puis supprimez le state local (**uniquement avec LocalStack, jamais sur un vrai compte AWS**) :

```bash
rm -f terraform.tfstate terraform.tfstate.backup
```

## 6. Dépannage : erreurs rencontrées

| Erreur | Cause | Solution |
|---|---|---|
| `no valid credential sources found` / `IMDS ... i/o timeout` | Aucun identifiant AWS trouvé | Ajouter `access_key` et `secret_key` dans le provider |
| `UnrecognizedClientException: security token ... is invalid` | Un service n'a pas d'endpoint, la requête part vers le vrai AWS | Ajouter l'endpoint du service (`ssm`, etc.) |
| `InternalError` / `Docker not available` sur EC2 | LocalStack utilise le gestionnaire Docker pour EC2 | Relancer avec `-e EC2_VM_MANAGER=mock` |
| `InvalidAMIID.NotFound` | L'AMI n'existe pas dans LocalStack (ou valeur factice `ami-xxxxxxxx`) | Utiliser un ID listé par `describe-images` |
| `Still creating...` qui dure | Terraform réessaie après une erreur 500 | `Ctrl+C`, corriger la cause, relancer |
| State qui ne correspond plus aux ressources | LocalStack a été redémarré | Supprimer `terraform.tfstate*` (LocalStack uniquement) |

## 7. Parcours d'exercices

Cochez au fur et à mesure.

**Niveau 1 : bases du langage (sans cloud)**
- [ ] Créer un fichier avec le provider `local` (`local_file`) et le détruire
- [ ] Utiliser le provider `random` (`random_pet`) et lire le **state** (`terraform show`)
- [ ] Ajouter des **variables** (`variable`), des **outputs** (`output`) et un fichier `.tfvars`

**Niveau 2 : AWS simulé**
- [ ] Créer un bucket S3
- [ ] Créer une table DynamoDB
- [ ] Créer un VPC avec un sous-réseau, sans module
- [ ] Déployer ce projet (VPC + 2 EC2) avec les modules

**Niveau 3 : structurer et réutiliser**
- [ ] Utiliser `count`, puis `for_each`, pour créer plusieurs ressources
- [ ] Écrire **votre propre module** local (`./modules/...`)
- [ ] Utiliser des **data sources** et des `locals`
- [ ] Ajouter des `outputs` (IDs, IP) et les lire avec `terraform output`

**Niveau 4 : pratiques de travail**
- [ ] Utiliser `terraform fmt` et `terraform validate`
- [ ] Comprendre `terraform plan -out` et `terraform state list`
- [ ] Expérimenter les **workspaces** (dev / prod)
- [ ] Découvrir le **backend distant** pour le state

**Étape finale (optionnelle)**
- [ ] Refaire un exercice sur un vrai compte AWS gratuit, avec un budget d'alerte, et un `terraform destroy` immédiat

## 8. Journal d'apprentissage

Copiez ce modèle après chaque séance.

```markdown
### Date : JJ/MM/AAAA
- **Exercice :**
- **Ce que j'ai compris :**
- **Erreurs rencontrées et solutions :**
- **Questions restantes :**
```

## 9. Bonnes pratiques

- Ajoutez un `.gitignore` avant le premier commit :

  ```gitignore
  .terraform/
  *.tfstate
  *.tfstate.*
  *.tfvars
  crash.log
  ```

- Ne versionnez jamais de clés, de tokens ni de state.
- Lancez toujours `terraform plan` avant `terraform apply`, et lisez-le.
- Détruisez ce que vous créez (`terraform destroy`) une fois l'exercice terminé.
- Sur un vrai compte AWS, créez une alerte de budget dès le premier jour. Certains services (NAT Gateway, par exemple) coûtent même sans trafic.

## 10. Limites de la simulation

- LocalStack n'est pas AWS : les permissions IAM, le réseau réel et la facturation ne sont pas reproduits fidèlement.
- En mode `mock`, les instances EC2 n'existent qu'en mémoire : pas de connexion SSH, pas de vrai système.
- Certains services sont absents ou approximatifs selon votre plan LocalStack. Consultez sa documentation.

## 11. Ressources

- Terraform Registry, ressource EC2 : https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance
- Module EC2 : https://registry.terraform.io/modules/terraform-aws-modules/ec2-instance/aws/latest
- Provider AWS : https://registry.terraform.io/providers/hashicorp/aws/latest/docs
- Tutoriels HashiCorp : https://developer.hashicorp.com/terraform/tutorials
- Documentation LocalStack : https://docs.localstack.cloud

- https://developer.hashicorp.com/terraform/tutorials/modules/module-private-registry-share

