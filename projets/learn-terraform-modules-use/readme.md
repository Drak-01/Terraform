# Créer un VPC et des instances EC2 avec Terraform et LocalStack

## Objectif
Utiliser **LocalStack** pour simuler AWS en local et déployer un VPC et des instances EC2 avec Terraform, sans compte AWS payant.

## Prérequis
- Docker installé
- Terraform installé
- Un compte gratuit LocalStack et son token (app.localstack.cloud)

## 1. Démarrer LocalStack

```bash
export LOCALSTACK_AUTH_TOKEN="votre-token"

docker run --rm -it -p 4566:4566 \
  -e LOCALSTACK_AUTH_TOKEN=$LOCALSTACK_AUTH_TOKEN \
  -e EC2_VM_MANAGER=mock \
  localstack/localstack
```

> `EC2_VM_MANAGER=mock` : les instances sont simulées en mémoire (pas besoin de Docker pour EC2).
> Laissez ce terminal ouvert et travaillez dans un autre.

## 2. Configurer le provider Terraform

Dans `main.tf` :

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

> Chaque service utilisé doit avoir son endpoint. Sinon l'appel part vers le vrai AWS.

## 3. Variables d'environnement (pour l'AWS CLI)

```bash
export AWS_ACCESS_KEY_ID="test"
export AWS_SECRET_ACCESS_KEY="test"
export AWS_DEFAULT_REGION="us-east-1"
```

> Avec LocalStack, les valeurs `test` suffisent.

## 4. Choisir une AMI valide

Une AMI est le modèle (système d'exploitation) d'une instance EC2. Les vraies AMI d'AWS n'existent pas dans LocalStack.

```bash
aws --endpoint-url=http://localhost:4566 ec2 describe-images \
  --query 'Images[].[ImageId,Name]' --output table
```

Copiez un identifiant `ami-...` et mettez-le dans la configuration EC2 à la place de `ami-xxxxxxxx`.

## 5. Déployer


- terraform init
[init](./assets/01.png)

- terraform validate

[init](./assets/02.png)

- terraform apply
[init](./assets/03.png)

## 6. Nettoyer

```bash
terraform destroy
```

## Erreurs rencontrées

| Erreur | Cause | Solution |
|---|---|---|
| `no valid credential sources` | Aucun identifiant trouvé | Ajouter `access_key` et `secret_key` dans le provider |
| `security token included in the request is invalid` | Un service n'a pas d'endpoint, la requête part vers le vrai AWS | Ajouter l'endpoint du service (`ssm`, etc.) |
| `InternalError` sur `RunInstances` | Gestionnaire Docker sans socket monté | Utiliser `EC2_VM_MANAGER=mock` |
| `InvalidAMIID.NotFound` | AMI inexistante dans LocalStack | Utiliser un ID listé par `describe-images` |