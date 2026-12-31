output "eks_cluster_role_arn" {
  value = module.iam.eks_cluster_role_arn
}

output "eks_node_role_arn" {
  value = module.iam.eks_node_role_arn
}

output "ebs_csi_role_arn" {
  value = module.iam.ebs_csi_role_arn
}

output "eso_role_arn" {
  value = module.iam.eso_role_arn
}

output "velero_role_arn" {
  value = module.iam.velero_role_arn
}

output "github_actions_role_arn" {
  value = module.iam.github_actions_role_arn
}

output "github_oidc_provider_arn" {
  value = module.iam.github_oidc_provider_arn
}
