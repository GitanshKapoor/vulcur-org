output "aurora_cluster_id" {
  description = "Aurora cluster identifier"
  value       = aws_rds_cluster.this.id
}

output "aurora_cluster_endpoint" {
  description = "Aurora writer endpoint"
  value       = aws_rds_cluster.this.endpoint
}

output "aurora_reader_endpoint" {
  description = "Aurora reader endpoint"
  value       = aws_rds_cluster.this.reader_endpoint
}

output "db_port" {
  description = "Aurora PostgreSQL port"
  value       = aws_rds_cluster.this.port
}

output "db_name" {
  description = "Initial database name"
  value       = aws_rds_cluster.this.database_name
}

output "db_secret_arn" {
  description = "Secrets Manager ARN containing Aurora credentials for ESO"
  value       = aws_secretsmanager_secret.aurora.arn
}

output "db_secret_name" {
  description = "Secrets Manager secret name for ESO ExternalSecret"
  value       = aws_secretsmanager_secret.aurora.name
}
