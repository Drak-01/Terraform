variable "vpc_name" {
  description = "VPC - Réseau Hakilox"
  type = string
  default = "hakiloxVPC"
}

variable "vpc_cidr" {
  description = "Address IP - VPC"
  type = string
  default = "10.0.0.0/16"
}

variable "vpc_azs" {
  description = "Zones disponible pour le VPC"
  type = list(string)
  default = [ "us-east-1a", "us-east-1b", "us-east-1c" ]
}

variable "vpc_private_subnets" {
  description = "Sous réseau privée du VPC"
  type = list(string)
  default = [ "10.0.1.0/24", "10.0.2.0/24" ]
}

variable "vpc_public_subnets" {
  description = "Public réseau - VPC"
  type = list(string)
  default = [ "10.0.101.0/24", "10.0.102.0/24" ]
}

variable "vpc_enable_nat_gateway" {
  description = "Activer NAT gateway - VPC"
  type = bool
  default = true
}

variable "vpc_tags" {
  description = "Tags - applique au VPC"
  type = map(string)
  default = {
    Terraform = "true"
    Environment = "dev"
  }
}

variable "vpc_vpn" {
  description = "Connexion VPN - VPC"
  type = bool
  default = true
}