# NAT Instance Module - Provides internet access for private subnets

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

# NAT Instance in each public subnet
resource "aws_instance" "nat" {
  count = length(var.public_subnet_ids)

  ami                     = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [var.nat_security_group_id]
  subnet_id              = var.public_subnet_ids[count.index]
  source_dest_check      = false  # Required for NAT functionality

  # User data to configure NAT functionality
  user_data = base64encode(templatefile("${path.module}/nat_userdata.sh", {
    vpc_cidr = var.vpc_cidr
  }))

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

  tags = {
    Name = "${var.project_name}-nat-${count.index + 1}"
    Role = "NAT"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Elastic IP for each NAT instance
resource "aws_eip" "nat" {
  count = length(aws_instance.nat)

  instance = aws_instance.nat[count.index].id
  domain   = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip-${count.index + 1}"
  }

  depends_on = [var.internet_gateway_id]
}

# Route for private subnets to use NAT instances
resource "aws_route" "private_nat" {
  count = length(var.private_route_table_ids)

  route_table_id         = var.private_route_table_ids[count.index]
  destination_cidr_block = "0.0.0.0/0"
  instance_id           = aws_instance.nat[count.index].id

  depends_on = [aws_instance.nat]
}