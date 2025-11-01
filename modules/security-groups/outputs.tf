output "load_balancer_sg_id" {
  description = "Security Group ID for Load Balancer"
  value       = aws_security_group.load_balancer.id
}

output "bastion_sg_id" {
  description = "Security Group ID for Bastion Host"
  value       = aws_security_group.bastion.id
}

output "nat_instance_sg_id" {
  description = "Security Group ID for NAT Instance"
  value       = aws_security_group.nat_instance.id
}

output "app_servers_sg_id" {
  description = "Security Group ID for Application Servers"
  value       = aws_security_group.app_servers.id
}

output "database_sg_id" {
  description = "Security Group ID for Database"
  value       = aws_security_group.database.id
}