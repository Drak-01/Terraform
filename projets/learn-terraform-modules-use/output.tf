output "vpc_public_subnets" {
    description = "IDs de VPC public subnets"
    value = module.vpc.public_subnets
}

output "ec2_instance_public_ips" {
  description = "Public IP addresses of EC2 instances"
  value       = module.ec2_instances[*].public_ip
}