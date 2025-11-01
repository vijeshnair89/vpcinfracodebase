output "nat_instance_ids" {
  description = "IDs of the NAT instances"
  value       = aws_instance.nat[*].id
}

output "nat_instance_private_ips" {
  description = "Private IP addresses of NAT instances"
  value       = aws_instance.nat[*].private_ip
}

output "nat_instance_public_ips" {
  description = "Elastic IP addresses of NAT instances"
  value       = aws_eip.nat[*].public_ip
}