output "cluster_name" {
  value = module.compute.cluster_name
}

output "cluster_arn" {
  value = module.compute.cluster_arn
}

output "cluster_endpoint" {
  value = module.compute.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  value     = module.compute.cluster_certificate_authority_data
  sensitive = true
}

output "cluster_security_group_id" {
  value = module.compute.cluster_security_group_id
}
