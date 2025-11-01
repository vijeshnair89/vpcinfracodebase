#!/bin/bash

# VPC Infrastructure Deployment Script
# This script helps deploy the Terraform infrastructure with proper checks

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."

    # Check if terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_error "Terraform is not installed. Please install Terraform >= 1.0"
        exit 1
    fi

    # Check terraform version
    TERRAFORM_VERSION=$(terraform version -json | jq -r '.terraform_version')
    print_status "Terraform version: $TERRAFORM_VERSION"

    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI is not installed. Please install AWS CLI"
        exit 1
    fi

    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Please run 'aws configure'"
        exit 1
    fi

    print_success "Prerequisites check passed"
}

# Function to validate terraform.tfvars
validate_tfvars() {
    print_status "Validating terraform.tfvars..."

    if [ ! -f "terraform.tfvars" ]; then
        print_warning "terraform.tfvars not found. Creating from example..."
        cp terraform.tfvars.example terraform.tfvars
        print_error "Please edit terraform.tfvars with your values before proceeding"
        exit 1
    fi

    # Check required variables
    if ! grep -q "key_pair_name" terraform.tfvars || grep -q "YOUR_KEYPAIR" terraform.tfvars; then
        print_error "Please set key_pair_name in terraform.tfvars"
        exit 1
    fi

    if ! grep -q "allowed_cidr_blocks" terraform.tfvars || grep -q "YOUR_PUBLIC_IP" terraform.tfvars; then
        print_error "Please set allowed_cidr_blocks in terraform.tfvars"
        exit 1
    fi

    print_success "terraform.tfvars validation passed"
}

# Function to initialize terraform
init_terraform() {
    print_status "Initializing Terraform..."

    terraform init

    if [ $? -eq 0 ]; then
        print_success "Terraform initialized successfully"
    else
        print_error "Terraform initialization failed"
        exit 1
    fi
}

# Function to validate terraform configuration
validate_terraform() {
    print_status "Validating Terraform configuration..."

    terraform validate

    if [ $? -eq 0 ]; then
        print_success "Terraform configuration is valid"
    else
        print_error "Terraform configuration validation failed"
        exit 1
    fi
}

# Function to plan deployment
plan_deployment() {
    print_status "Planning deployment..."

    terraform plan -out=tfplan

    if [ $? -eq 0 ]; then
        print_success "Terraform plan completed successfully"
    else
        print_error "Terraform planning failed"
        exit 1
    fi
}

# Function to apply deployment
apply_deployment() {
    print_status "Applying deployment..."

    terraform apply tfplan

    if [ $? -eq 0 ]; then
        print_success "Infrastructure deployed successfully!"
        rm tfplan
    else
        print_error "Deployment failed"
        exit 1
    fi
}

# Function to show outputs
show_outputs() {
    print_status "Deployment completed! Here are the important outputs:"
    echo
    echo "=== Infrastructure Outputs ==="
    terraform output
    echo
    echo "=== Access Information ==="
    echo "Load Balancer URL: http://$(terraform output -raw load_balancer_dns_name)"
    echo "Bastion SSH: ssh -i ~/.ssh/$(terraform output -raw key_pair_name).pem ec2-user@$(terraform output -raw bastion_public_ip)"
    echo
    print_warning "Make sure your security group allows access from your IP address!"
}

# Function to destroy infrastructure
destroy_infrastructure() {
    print_warning "This will destroy ALL infrastructure resources!"
    read -p "Are you sure? (yes/no): " -r

    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        print_status "Destroying infrastructure..."
        terraform destroy -auto-approve

        if [ $? -eq 0 ]; then
            print_success "Infrastructure destroyed successfully"
        else
            print_error "Destruction failed"
            exit 1
        fi
    else
        print_status "Destruction cancelled"
    fi
}

# Main script logic
case "${1:-deploy}" in
    "deploy")
        print_status "Starting deployment process..."
        check_prerequisites
        validate_tfvars
        init_terraform
        validate_terraform
        plan_deployment

        echo
        print_warning "Review the plan above. Do you want to proceed with deployment?"
        read -p "Continue? (yes/no): " -r

        if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
            apply_deployment
            show_outputs
        else
            print_status "Deployment cancelled"
            rm -f tfplan
        fi
        ;;
    "plan")
        check_prerequisites
        validate_tfvars
        init_terraform
        validate_terraform
        plan_deployment
        ;;
    "destroy")
        check_prerequisites
        destroy_infrastructure
        ;;
    "outputs")
        show_outputs
        ;;
    "validate")
        check_prerequisites
        validate_tfvars
        init_terraform
        validate_terraform
        print_success "All validations passed!"
        ;;
    *)
        echo "Usage: $0 {deploy|plan|destroy|outputs|validate}"
        echo
        echo "Commands:"
        echo "  deploy   - Deploy the infrastructure (default)"
        echo "  plan     - Show what will be created/changed"
        echo "  destroy  - Destroy all infrastructure"
        echo "  outputs  - Show current infrastructure outputs"
        echo "  validate - Validate configuration and prerequisites"
        exit 1
        ;;
esac