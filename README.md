# VPC Infrastructure with Terraform

This repository contains Terraform configurations for deploying a secure, highly available AWS VPC infrastructure across multiple availability zones with auto-scaling application servers.

## Architecture Overview

The infrastructure includes:

- **VPC**: Multi-AZ virtual private cloud with public and private subnets
- **Internet Gateway**: Provides internet access to public subnets
- **NAT Instances**: Provide internet access for private subnets (one per AZ)
- **Bastion Host**: Secure access point for private resources
- **Application Load Balancer**: Distributes traffic across application servers
- **Auto Scaling Group**: Automatically scales application servers based on demand
- **Security Groups**: Implement least privilege access controls
- **CloudWatch**: Logging and monitoring for all components

## Security Features

- **Encrypted Storage**: All EBS volumes are encrypted at rest
- **VPC Flow Logs**: Network traffic monitoring
- **Security Groups**: Least privilege access (no 0.0.0.0/0 except where necessary)
- **Bastion Hardening**: SSH hardening, fail2ban, audit logging
- **IAM Roles**: Minimal required permissions for each component
- **Session Manager**: Secure access without SSH keys
- **ALB Access Logs**: Application access logging to S3

## Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** >= 1.0 installed
3. **EC2 Key Pair** created in your target region
4. **S3 Bucket** for Terraform state (if using remote backend)
5. **DynamoDB Table** for state locking (if using remote backend)

## Quick Start

### 1. Clone and Configure

```bash
git clone <repository-url>
cd vpc-infrastructure-terraform
```

### 2. Configure Backend (Recommended)

Update `backend.tf` with your S3 bucket and DynamoDB table:

```hcl
backend "s3" {
  bucket         = "your-terraform-state-bucket"
  key            = "vpc-infrastructure/terraform.tfstate"
  region         = "us-east-1"
  encrypt        = true
  dynamodb_table = "terraform-state-locks"
}
```

### 3. Set Variables

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
project_name        = "my-vpc-infrastructure"
environment        = "dev"
key_pair_name      = "my-keypair"
allowed_cidr_blocks = ["YOUR_PUBLIC_IP/32"]
```

### 4. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Plan deployment
terraform plan

# Apply configuration
terraform apply
```

## Configuration

### Required Variables

- `key_pair_name`: EC2 Key Pair for instance access
- `allowed_cidr_blocks`: Your public IP addresses for bastion access

### Optional Variables

- `ssl_certificate_arn`: SSL certificate for HTTPS listener
- Instance types and Auto Scaling parameters
- VPC and subnet CIDR blocks

## Security Best Practices Implemented

### Network Security
- Private subnets for application servers
- NAT instances instead of NAT Gateway (cost optimization)
- Security groups with minimal required access
- VPC Flow Logs enabled

### Instance Security
- Encrypted EBS volumes
- IMDSv2 enforced (Instance Metadata Service)
- CloudWatch logging enabled
- Automatic security updates configured
- SSH hardening on bastion host

### Access Control
- IAM roles with minimal permissions
- Session Manager for secure access
- Bastion host for private resource access
- Fail2ban on bastion host

## Accessing the Infrastructure

### Application Access
```bash
# Access your application via load balancer
curl http://$(terraform output -raw load_balancer_dns_name)
```

### Bastion Host Access
```bash
# SSH to bastion host
ssh -i ~/.ssh/YOUR_KEY.pem ec2-user@$(terraform output -raw bastion_public_ip)

# From bastion, access private instances
ssh -i ~/.ssh/YOUR_KEY.pem ec2-user@PRIVATE_INSTANCE_IP
```

### Session Manager Access
```bash
# Access instances without SSH
aws ssm start-session --target INSTANCE_ID
```

## Monitoring and Logging

### CloudWatch Logs
- `/aws/vpc/flowlogs`: VPC Flow Logs
- `/aws/ec2/bastion`: Bastion host logs
- `/aws/ec2/app-servers`: Application server logs

### CloudWatch Metrics
- Auto Scaling metrics and alarms
- Custom application metrics
- Load balancer metrics

## Cost Optimization

- Uses NAT instances instead of NAT Gateway
- gp3 EBS volumes for better price/performance
- T3 instances for burstable performance
- Lifecycle policies for log retention

## Cleanup

```bash
# Destroy all resources
terraform destroy
```

**Warning**: This will delete all resources. Ensure you have backups if needed.

## Customization

### Adding SSL Certificate
```hcl
ssl_certificate_arn = "arn:aws:acm:region:account:certificate/certificate-id"
```

### Scaling Configuration
```hcl
min_size         = 2
max_size         = 10
desired_capacity = 4
```

### Instance Types
```hcl
bastion_instance_type = "t3.small"
nat_instance_type     = "t3.small"
app_instance_type     = "t3.medium"
```

## Troubleshooting

### Common Issues

1. **Key Pair Not Found**: Ensure the key pair exists in your target region
2. **Access Denied**: Check IAM permissions and security group rules
3. **Backend Error**: Verify S3 bucket and DynamoDB table exist
4. **Instance Launch Fails**: Check subnet capacity and quotas

### Debug Commands
```bash
# View detailed logs
terraform apply -auto-approve -var="environment=dev" TF_LOG=DEBUG

# Check resource state
terraform state list
terraform state show <resource>

# Import existing resources
terraform import <resource> <id>
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes following security best practices
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For questions or issues:
1. Check the troubleshooting section
2. Review AWS documentation
3. Open an issue in this repository