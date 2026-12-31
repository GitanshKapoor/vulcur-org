output "velero_backup_bucket" {
  value = aws_s3_bucket.velero_backups.bucket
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
