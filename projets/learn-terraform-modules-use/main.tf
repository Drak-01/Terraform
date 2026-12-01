provider "aws" {

    region = "us-east-1"
    access_key                  = "test"
    secret_key                  = "test"
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_requesting_account_id  = true
    s3_use_path_style           = true

    endpoints {
        ec2 = "http://localhost:4566"
        ssm = "http://localhost:4566"
        s3  = "http://localhost:4566"
        iam = "http://localhost:4566"
        sts = "http://localhost:4566"
    }

    default_tags {
      tags = {
        hashicorp-learn = "module-use"
      }
    }
  
}


#  Création de VPC
module "vpc" {
    source = "terraform-aws-modules/vpc/aws"
    version = "3.18.1"

    name = var.vpc_name
    cidr = var.vpc_cidr

    azs             = var.vpc_azs
    private_subnets = var.vpc_private_subnets
    public_subnets  = var.vpc_public_subnets

    enable_nat_gateway = var.vpc_enable_nat_gateway
    enable_vpn_gateway = var.vpc_vpn

    tags = var.vpc_tags
}

module "ec2_instances" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "4.3.0"

  count = 2
  name  = "my-ec2-cluster-${count.index}"

  ami                    = "ami-1e749f67"
  instance_type          = "t3.micro"
  vpc_security_group_ids = [module.vpc.default_security_group_id]
  subnet_id              = module.vpc.public_subnets[0]

  tags = {
    Terraform   = "true"
    Environment = "dev"
  }
}