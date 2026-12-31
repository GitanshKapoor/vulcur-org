output "aurora_cluster_id" {
  value = module.db.aurora_cluster_id
}

output "aurora_cluster_endpoint" {
  value = module.db.aurora_cluster_endpoint
}

output "aurora_reader_endpoint" {
  value = module.db.aurora_reader_endpoint
}

output "db_port" {
  value = module.db.db_port
}

output "db_name" {
  value = module.db.db_name
}

output "db_secret_arn" {
  value = module.db.db_secret_arn
}

output "db_secret_name" {
  value = module.db.db_secret_name
}
