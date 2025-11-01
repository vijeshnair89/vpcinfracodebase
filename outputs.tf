# Output values for the infrastructure

# VPC Outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

# Bastion Host Outputs
output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = module.bastion.bastion_public_ip
}

output "bastion_ssh_command" {
  description = "SSH command to connect to bastion host"
  value       = "ssh -i ~/.ssh/${var.key_pair_name}.pem ec2-user@${module.bastion.bastion_public_ip}"
}

# NAT Instance Outputs
output "nat_instance_public_ips" {
  description = "Public IP addresses of NAT instances"
  value       = module.nat_instance.nat_instance_public_ips
}

# Load Balancer Outputs
output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = module.load_balancer.load_balancer_dns_name
}

output "load_balancer_url" {
  description = "URL to access the load balancer"
  value       = "http://${module.load_balancer.load_balancer_dns_name}"
}

# Auto Scaling Outputs
output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.auto_scaling.autoscaling_group_name
}

# Security Group IDs
output "security_group_ids" {
  description = "Security Group IDs"
  value = {
    load_balancer = module.security_groups.load_balancer_sg_id
    bastion       = module.security_groups.bastion_sg_id
    nat_instance  = module.security_groups.nat_instance_sg_id
    app_servers   = module.security_groups.app_servers_sg_id
    database      = module.security_groups.database_sg_id
  }
}

# Access Instructions
output "access_instructions" {
  description = "Instructions for accessing the infrastructure"
  value = {
    load_balancer = "Access your application at: http://${module.load_balancer.load_balancer_dns_name}"
    bastion_ssh   = "Connect to bastion: ssh -i ~/.ssh/${var.key_pair_name}.pem ec2-user@${module.bastion.bastion_public_ip}"
    note         = "Ensure your IP is in the allowed_cidr_blocks variable to access the bastion host"
  }
}