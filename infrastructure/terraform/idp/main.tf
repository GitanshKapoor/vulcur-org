data "terraform_remote_state" "compute" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/dev/compute.tfstate"
    region = var.aws_region
  }
}

# Add platform Helm releases & Kubernetes resources here:
# - Argo CD (helm_release)
# - External Secrets Operator (helm_release + ClusterSecretStore for AWS Secrets Manager)
# - Velero (helm_release + velero-plugin-for-aws, S3 backup bucket & EBS snapshot permissions via Pod Identity)
# - Gateway API CRDs / Envoy Gateway or AWS Load Balancer Controller
# - Monitoring / Logging stack
