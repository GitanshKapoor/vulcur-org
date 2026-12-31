output "repository_urls" {
  description = "Map of microservice name to ECR repository URL"
  value       = { for k, v in aws_ecr_repository.service : k => v.repository_url }
}

output "repository_arns" {
  description = "Map of microservice name to ECR repository ARN"
  value       = { for k, v in aws_ecr_repository.service : k => v.arn }
}
