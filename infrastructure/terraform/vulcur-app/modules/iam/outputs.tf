output "eks_cluster_role_arn" {
  description = "ARN of the EKS cluster IAM role"
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "ARN of the EKS worker node IAM role"
  value       = aws_iam_role.eks_node.arn
}

output "ebs_csi_role_arn" {
  description = "ARN of the EBS CSI Pod Identity IAM role"
  value       = aws_iam_role.ebs_csi.arn
}

output "eso_role_arn" {
  description = "ARN of the External Secrets Operator Pod Identity IAM role"
  value       = aws_iam_role.eso.arn
}

output "velero_role_arn" {
  description = "ARN of the Velero Pod Identity IAM role"
  value       = aws_iam_role.velero.arn
}

output "github_actions_role_arn" {
  description = "ARN of the least-privilege GitHub Actions OIDC IAM role"
  value       = try(aws_iam_role.github_actions[0].arn, "")
}

output "github_oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider"
  value       = local.github_oidc_arn
}
