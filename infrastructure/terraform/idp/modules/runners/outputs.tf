output "runner_vpc_id" {
  value = aws_vpc.runners.id
}

output "runner_vpc_cidr" {
  value = aws_vpc.runners.cidr_block
}

output "transit_gateway_id" {
  value = aws_ec2_transit_gateway.this.id
}

output "runner_cluster_name" {
  value = aws_eks_cluster.runners.name
}

output "runner_cluster_endpoint" {
  value = aws_eks_cluster.runners.endpoint
}

output "runner_cluster_ca" {
  value = aws_eks_cluster.runners.certificate_authority[0].data
}

output "github_runner_secret_name" {
  value = aws_secretsmanager_secret.github_runner.name
}

output "internal_sonarqube_url" {
  value = "https://${aws_route53_record.sast_internal.fqdn}"
}
