output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "private_subnet_cidrs" {
  description = "CIDR blocks of the private subnets"
  value       = aws_subnet.private[*].cidr_block
}

output "db_subnet_ids" {
  description = "IDs of the isolated DB subnets"
  value       = aws_subnet.db[*].id
}

output "db_subnet_cidrs" {
  description = "CIDR blocks of the isolated DB subnets"
  value       = aws_subnet.db[*].cidr_block
}

output "idp_db_subnet_ids" {
  description = "IDs of the dedicated isolated IDP DB subnets"
  value       = aws_subnet.idp_db[*].id
}

output "idp_db_subnet_cidrs" {
  description = "CIDR blocks of the dedicated isolated IDP DB subnets"
  value       = aws_subnet.idp_db[*].cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "public_subnet_cidrs" {
  description = "CIDR blocks of the public subnets"
  value       = aws_subnet.public[*].cidr_block
}

output "private_route_table_ids" {
  description = "IDs of the private route tables"
  value       = aws_route_table.private[*].id
}

output "nat_gateway_ids" {
  description = "IDs of the NAT Gateways"
  value       = aws_nat_gateway.this[*].id
}

output "nat_public_ips" {
  description = "Elastic IPs attached to the NAT Gateways"
  value       = aws_eip.nat[*].public_ip
}

output "availability_zones" {
  description = "Availability Zones used by the subnets"
  value       = aws_subnet.private[*].availability_zone
}

output "vpc_internal_security_group_id" {
  description = "Security group ID allowing access only from VPC CIDR and VPN CIDR(s)"
  value       = aws_security_group.vpc_internal.id
}
