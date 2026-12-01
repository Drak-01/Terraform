# Notions de base

Le main.tf : Dans la racine du dossiers. 

- Terraform block 

Contient la configuration de terraform, providers à installer et leurs versions.

- Providers : est l'ensemble plugin que terraform utilise pour créer gérer les ressources.

- Resources : Sont les composantes physiques comme docker container, nginx images, s3 etc... qui seront managé chez le fournisseur.

## Quelque commande :

- terraform fmt : 
- terraform validate :
- terraform show :
- terraform apply :
- terraform state list : 

## Comment modifier les ressources

il suffit de change directement le champs concernet.

## Destroy 
terraform destroy

# Définir les entrés variables

créer le fichiers : variables.tf

syntaxe : 

variables "name_variable" {
    attribut = "value"
}


## Query  data with output

créer output.tf : nous allons définir l'ensemble des élements à récupèrer.

et apply 
