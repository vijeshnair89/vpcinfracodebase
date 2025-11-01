# Main Terraform configuration - Orchestrates all modules

# VPC Module - Creates networking foundation
module "vpc" {
  source = "./modules/vpc"

  project_name           = var.project_name
  vpc_cidr              = var.vpc_cidr
  availability_zones    = var.availability_zones
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
}

# Security Groups Module - Implements security controls
module "security_groups" {
  source = "./modules/security-groups"

  project_name           = var.project_name
  vpc_id                = module.vpc.vpc_id
  allowed_cidr_blocks   = var.allowed_cidr_blocks
  private_subnet_cidrs  = var.private_subnet_cidrs
}

# NAT Instance Module - Provides internet access for private subnets
module "nat_instance" {
  source = "./modules/nat-instance"

  project_name              = var.project_name
  instance_type            = var.nat_instance_type
  key_pair_name           = var.key_pair_name
  public_subnet_ids       = module.vpc.public_subnet_ids
  private_route_table_ids = module.vpc.private_route_table_ids
  nat_security_group_id   = module.security_groups.nat_instance_sg_id
  internet_gateway_id     = module.vpc.internet_gateway_id
  vpc_cidr               = var.vpc_cidr
}

# Bastion Host Module - Provides secure access
module "bastion" {
  source = "./modules/bastion"

  project_name              = var.project_name
  instance_type            = var.bastion_instance_type
  key_pair_name           = var.key_pair_name
  public_subnet_ids       = module.vpc.public_subnet_ids
  bastion_security_group_id = module.security_groups.bastion_sg_id
  internet_gateway_id     = module.vpc.internet_gateway_id
}

# Load Balancer Module - Distributes traffic
module "load_balancer" {
  source = "./modules/load-balancer"

  project_name                      = var.project_name
  environment                      = var.environment
  vpc_id                          = module.vpc.vpc_id
  public_subnet_ids               = module.vpc.public_subnet_ids
  load_balancer_security_group_id = module.security_groups.load_balancer_sg_id
  ssl_certificate_arn             = var.ssl_certificate_arn
}

# Auto Scaling Module - Manages application servers
module "auto_scaling" {
  source = "./modules/auto-scaling"

  project_name           = var.project_name
  environment           = var.environment
  instance_type         = var.app_instance_type
  key_pair_name        = var.key_pair_name
  private_subnet_ids   = module.vpc.private_subnet_ids
  app_security_group_id = module.security_groups.app_servers_sg_id
  target_group_arns    = [
    module.load_balancer.target_group_http_arn,
    module.load_balancer.target_group_app_arn
  ]
  min_size             = var.min_size
  max_size             = var.max_size
  desired_capacity     = var.desired_capacity
}

# CloudWatch Log Groups for centralized logging
resource "aws_cloudwatch_log_group" "app_servers" {
  name              = "/aws/ec2/app-servers"
  retention_in_days = 14

  tags = {
    Name        = "${var.project_name}-app-servers-logs"
    Environment = var.environment
  }
}