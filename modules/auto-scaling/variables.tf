variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "instance_type" {
  description = "Instance type for application servers"
  type        = string
}

variable "key_pair_name" {
  description = "EC2 Key Pair name"
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of private subnets for Auto Scaling Group"
  type        = list(string)
}

variable "app_security_group_id" {
  description = "Security Group ID for application servers"
  type        = string
}

variable "target_group_arns" {
  description = "ARNs of target groups for Auto Scaling Group"
  type        = list(string)
}

variable "min_size" {
  description = "Minimum number of instances in Auto Scaling Group"
  type        = number
}

variable "max_size" {
  description = "Maximum number of instances in Auto Scaling Group"
  type        = number
}

variable "desired_capacity" {
  description = "Desired number of instances in Auto Scaling Group"
  type        = number
}