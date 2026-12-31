output "velero_backup_bucket" {
  value = module.idp.velero_backup_bucket
}

output "argocd_namespace" {
  value = module.idp.argocd_namespace
}

output "argo_rollouts_namespace" {
  value = module.idp.argo_rollouts_namespace
}

output "eso_namespace" {
  value = module.idp.eso_namespace
}

output "cert_manager_namespace" {
  value = module.idp.cert_manager_namespace
}

output "velero_namespace" {
  value = module.idp.velero_namespace
}
