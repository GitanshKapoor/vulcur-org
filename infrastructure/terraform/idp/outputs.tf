output "velero_backup_bucket" {
  description = "S3 bucket storing Velero backups"
  value       = aws_s3_bucket.velero_backups.bucket
}

output "velero_role_arn" {
  description = "IAM role ARN for Velero Pod Identity"
  value       = data.terraform_remote_state.iam.outputs.velero_role_arn
}

output "argocd_namespace" {
  value = helm_release.argocd.namespace
}

output "argo_rollouts_namespace" {
  value = helm_release.argo_rollouts.namespace
}

output "eso_namespace" {
  value = helm_release.external_secrets.namespace
}

output "cert_manager_namespace" {
  value = helm_release.cert_manager.namespace
}

output "velero_namespace" {
  value = helm_release.velero.namespace
}
