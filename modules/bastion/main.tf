# Bastion Host Module - Provides secure access to private resources

# Data source to get the latest Amazon Linux 2 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Bastion Host Instance
resource "aws_instance" "bastion" {
  ami                     = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [var.bastion_security_group_id]
  subnet_id              = var.public_subnet_ids[1]  # Deploy in second AZ for the diagram

  # Associate public IP
  associate_public_ip_address = true

  # User data for bastion configuration
  user_data = base64encode(templatefile("${path.module}/bastion_userdata.sh", {}))

  # Root volume encryption
  root_block_device {
    volume_type           = "gp3"
    volume_size          = 8
    encrypted            = true
    delete_on_termination = true
  }

  # Instance metadata options for security
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                = "required"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  # Monitoring enabled
  monitoring = true

  tags = {
    Name = "${var.project_name}-bastion"
    Role = "Bastion"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Elastic IP for bastion host
resource "aws_eip" "bastion" {
  instance = aws_instance.bastion.id
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-bastion-eip"
  }

  depends_on = [var.internet_gateway_id]
}

# CloudWatch Log Group for bastion logs
resource "aws_cloudwatch_log_group" "bastion" {
  name              = "/aws/ec2/bastion"
  retention_in_days = 30

  tags = {
    Name = "${var.project_name}-bastion-logs"
  }
}

# IAM Role for bastion host
resource "aws_iam_role" "bastion" {
  name = "${var.project_name}-bastion-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-bastion-role"
  }
}

# IAM Policy for bastion host (minimal permissions)
resource "aws_iam_role_policy" "bastion" {
  name = "${var.project_name}-bastion-policy"
  role = aws_iam_role.bastion.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams",
          "ec2:DescribeInstances"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM Instance Profile for bastion host
resource "aws_iam_instance_profile" "bastion" {
  name = "${var.project_name}-bastion-profile"
  role = aws_iam_role.bastion.name
}

# Attach the instance profile to the bastion host
resource "aws_instance" "bastion_with_profile" {
  count = 0  # We'll update the main bastion instance instead

  # This resource is used to attach the IAM instance profile
  # to the existing bastion instance using a separate resource
}

# Update bastion instance with IAM instance profile
resource "aws_ec2_instance_attribute" "bastion_iam" {
  instance_id = aws_instance.bastion.id
  iam_instance_profile {
    name = aws_iam_instance_profile.bastion.name
  }
}