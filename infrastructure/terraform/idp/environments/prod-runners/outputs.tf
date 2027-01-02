output "runner_vpc_id" {
  value = module.runners.runner_vpc_id
}

output "runner_vpc_cidr" {
  value = module.runners.runner_vpc_cidr
}

output "transit_gateway_id" {
  value = module.runners.transit_gateway_id
}

output "runner_cluster_name" {
  value = module.runners.runner_cluster_name
}

output "runner_cluster_endpoint" {
  value = module.runners.runner_cluster_endpoint
}

output "internal_sonarqube_url" {
  value = module.runners.internal_sonarqube_url
}
