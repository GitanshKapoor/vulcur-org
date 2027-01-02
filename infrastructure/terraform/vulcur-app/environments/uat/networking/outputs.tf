output "vpc_id" {
  description = "VPC ID"
  value       = module.networking.vpc_id
}

output "vpc_cidr_block" {
  description = "VPC CIDR block"
  value       = module.networking.vpc_cidr_block
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.networking.private_subnet_ids
}

output "private_subnet_cidrs" {
  description = "Private subnet CIDRs"
  value       = module.networking.private_subnet_cidrs
}

output "db_subnet_ids" {
  description = "Isolated DB subnet IDs"
  value       = module.networking.db_subnet_ids
}

output "db_subnet_cidrs" {
  description = "Isolated DB subnet CIDRs"
  value       = module.networking.db_subnet_cidrs
}

output "idp_db_subnet_ids" {
  description = "Dedicated isolated IDP DB subnet IDs"
  value       = module.networking.idp_db_subnet_ids
}

output "idp_db_subnet_cidrs" {
  description = "Dedicated isolated IDP DB subnet CIDRs"
  value       = module.networking.idp_db_subnet_cidrs
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.networking.public_subnet_ids
}

output "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  value       = module.networking.public_subnet_cidrs
}

output "private_route_table_ids" {
  description = "Private route table IDs"
  value       = module.networking.private_route_table_ids
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs"
  value       = module.networking.nat_gateway_ids
}

output "nat_public_ips" {
  description = "NAT Gateway Elastic IPs"
  value       = module.networking.nat_public_ips
}

output "availability_zones" {
  description = "Availability Zones used"
  value       = module.networking.availability_zones
}

output "vpc_internal_security_group_id" {
  description = "Locked VPC internal security group ID"
  value       = module.networking.vpc_internal_security_group_id
}
