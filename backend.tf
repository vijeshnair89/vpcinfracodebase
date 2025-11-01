terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote backend configuration for state management
  # Replace with your actual S3 bucket and DynamoDB table
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "vpc-infrastructure/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-locks"
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region

  # Security: Add provider-level tags for resource management
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Owner       = var.owner_tag
    }
  }
}