# MODULE

## Module structure
Un module Terraform est un groupe de ressources réutilisable, regroupé dans un dossier. Au lieu de réécrire le même code plusieurs fois, vous l'écrivez une fois et vous l'appelez avec des paramètres.

'''

├── LICENSE # Licence du module
├── README.md # La documentation
├── main.tf
├── variables.tf
├── outputs.tf
|-- ./terraform # Contients les modules et plugins utilisé dans l'infrastructure.
'''

## Use a list of objects to configure CORS

Cross-Origin Resource Sharing (CORS) allows web developers to control where and how users access resources in their website. CORS configuration limits access to websites based on request headers, method, or originating domain. Add a new variable to modules/aws-s3-static-website/variables.tf to control your S3 bucket's CORS configuration.



