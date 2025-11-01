output "load_balancer_arn" {
  description = "ARN of the load balancer"
  value       = aws_lb.main.arn
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "load_balancer_zone_id" {
  description = "Zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}

output "target_group_http_arn" {
  description = "ARN of the HTTP target group"
  value       = aws_lb_target_group.app_http.arn
}

output "target_group_app_arn" {
  description = "ARN of the application target group"
  value       = aws_lb_target_group.app_custom.arn
}

output "alb_logs_bucket_name" {
  description = "Name of the S3 bucket for ALB access logs"
  value       = aws_s3_bucket.alb_logs.id
}