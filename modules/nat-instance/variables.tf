variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "instance_type" {
  description = "Instance type for NAT instances"
  type        = string
}

variable "key_pair_name" {
  description = "EC2 Key Pair name"
  type        = string
}

variable "public_subnet_ids" {
  description = "IDs of public subnets where NAT instances will be created"
  type        = list(string)
}

variable "private_route_table_ids" {
  description = "IDs of private route tables"
  type        = list(string)
}

variable "nat_security_group_id" {
  description = "Security Group ID for NAT instances"
  type        = string
}

variable "internet_gateway_id" {
  description = "Internet Gateway ID"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
}