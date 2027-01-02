data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    effect = "Allow"
    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

# 1. Argo CD (GitOps CD — TLS terminated at Envoy Gateway)
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = "argocd"
  create_namespace = true

  set {
    name  = "configs.params.server\\.insecure"
    value = "true"
  }
}

# 2. Argo Rollouts (Canary / Blue-Green progressive delivery + Dashboard)
resource "helm_release" "argo_rollouts" {
  name             = "argo-rollouts"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-rollouts"
  version          = var.argo_rollouts_chart_version
  namespace        = "argo-rollouts"
  create_namespace = true

  set {
    name  = "dashboard.enabled"
    value = "true"
  }
}

# 3. External Secrets Operator (uses Pod Identity role bound in compute)
resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = var.eso_chart_version
  namespace        = "external-secrets"
  create_namespace = true

  set {
    name  = "serviceAccount.name"
    value = "external-secrets"
  }
}

# 4. cert-manager (with Route53 DNS-01 Pod Identity + Gateway API support)
resource "aws_iam_role" "cert_manager" {
  name               = "${var.project_name}-${var.environment}-cert-manager-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

data "aws_iam_policy_document" "cert_manager_route53" {
  statement {
    effect    = "Allow"
    actions   = ["route53:GetChange"]
    resources = ["arn:aws:route53:::change/*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "route53:ChangeResourceRecordSets",
      "route53:ListResourceRecordSets"
    ]
    resources = ["arn:aws:route53:::hostedzone/*"]
  }

  statement {
    effect    = "Allow"
    actions   = ["route53:ListHostedZonesByName"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "cert_manager_route53" {
  name   = "${var.project_name}-${var.environment}-cert-manager-route53"
  role   = aws_iam_role.cert_manager.id
  policy = data.aws_iam_policy_document.cert_manager_route53.json
}

resource "aws_eks_pod_identity_association" "cert_manager" {
  cluster_name    = var.cluster_name
  namespace       = "cert-manager"
  service_account = "cert-manager"
  role_arn        = aws_iam_role.cert_manager.arn
}

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = var.cert_manager_chart_version
  namespace        = "cert-manager"
  create_namespace = true

  set {
    name  = "crds.enabled"
    value = "true"
  }

  set {
    name  = "serviceAccount.name"
    value = "cert-manager"
  }

  set {
    name  = "config.enableGatewayAPI"
    value = "true"
  }

  depends_on = [
    aws_eks_pod_identity_association.cert_manager,
    helm_release.envoy_gateway
  ]
}

# Cloudflare API token secret in AWS Secrets Manager (synced to cert-manager ns by ESO)
resource "aws_secretsmanager_secret" "cloudflare_token" {
  name                    = "${var.project_name}/${var.environment}/cloudflare-token"
  recovery_window_in_days = var.environment == "prod" ? 30 : 0
}

resource "aws_secretsmanager_secret_version" "cloudflare_token" {
  count = var.cloudflare_api_token != "" ? 1 : 0

  secret_id = aws_secretsmanager_secret.cloudflare_token.id
  secret_string = jsonencode({
    "api-token" = var.cloudflare_api_token
  })
}

# 5. Velero (S3 backup bucket + Pod Identity binding + Helm release)
resource "aws_s3_bucket" "velero_backups" {
  bucket = "${var.project_name}-${var.environment}-velero-backups-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "velero_backups" {
  bucket                  = aws_s3_bucket.velero_backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "velero_backups" {
  bucket = aws_s3_bucket.velero_backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_eks_pod_identity_association" "velero" {
  cluster_name    = var.cluster_name
  namespace       = "velero"
  service_account = "velero-server"
  role_arn        = var.velero_role_arn
}

resource "helm_release" "velero" {
  name             = "velero"
  repository       = "https://vmware-tanzu.github.io/helm-charts"
  chart            = "velero"
  version          = var.velero_chart_version
  namespace        = "velero"
  create_namespace = true

  set {
    name  = "upgradeCRDs"
    value = "false"
  }

  set {
    name  = "initContainers[0].name"
    value = "velero-plugin-for-aws"
  }

  set {
    name  = "initContainers[0].image"
    value = "velero/velero-plugin-for-aws:v1.11.0"
  }

  set {
    name  = "initContainers[0].volumeMounts[0].mountPath"
    value = "/target"
  }

  set {
    name  = "initContainers[0].volumeMounts[0].name"
    value = "plugins"
  }

  set {
    name  = "configuration.backupStorageLocation[0].name"
    value = "default"
  }

  set {
    name  = "configuration.backupStorageLocation[0].provider"
    value = "aws"
  }

  set {
    name  = "configuration.backupStorageLocation[0].bucket"
    value = aws_s3_bucket.velero_backups.bucket
  }

  set {
    name  = "configuration.backupStorageLocation[0].config.region"
    value = var.aws_region
  }

  set {
    name  = "configuration.volumeSnapshotLocation[0].name"
    value = "default"
  }

  set {
    name  = "configuration.volumeSnapshotLocation[0].provider"
    value = "aws"
  }

  set {
    name  = "configuration.volumeSnapshotLocation[0].config.region"
    value = var.aws_region
  }

  set {
    name  = "serviceAccount.server.name"
    value = "velero-server"
  }

  depends_on = [aws_eks_pod_identity_association.velero]
}

# 6. Envoy Gateway (Gateway API controller + CRDs)
resource "helm_release" "envoy_gateway" {
  name             = "envoy-gateway"
  repository       = "oci://docker.io/envoyproxy"
  chart            = "gateway-helm"
  version          = var.envoy_gateway_chart_version
  namespace        = "envoy-gateway-system"
  create_namespace = true
}

# 7. Metrics Server (enables CPU/memory metrics for HPA & kubectl top)
resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = var.metrics_server_chart_version
  namespace  = "kube-system"
}

# 8. Node Feature Discovery (NFD — exposes hardware/kernel/CPU feature labels on nodes)
resource "helm_release" "node_feature_discovery" {
  name             = "node-feature-discovery"
  repository       = "https://kubernetes-sigs.github.io/node-feature-discovery/charts"
  chart            = "node-feature-discovery"
  version          = var.nfd_chart_version != "" ? var.nfd_chart_version : null
  namespace        = "node-feature-discovery"
  create_namespace = true

  set {
    name  = "worker.tolerations[0].key"
    value = "workload"
  }

  set {
    name  = "worker.tolerations[0].operator"
    value = "Equal"
  }

  set {
    name  = "worker.tolerations[0].value"
    value = "idp"
  }

  set {
    name  = "worker.tolerations[0].effect"
    value = "NoSchedule"
  }

  set {
    name  = "master.resources.requests.cpu"
    value = "50m"
  }
  set {
    name  = "master.resources.requests.memory"
    value = "64Mi"
  }
  set {
    name  = "master.resources.limits.cpu"
    value = "200m"
  }
  set {
    name  = "master.resources.limits.memory"
    value = "128Mi"
  }

  set {
    name  = "worker.resources.requests.cpu"
    value = "50m"
  }
  set {
    name  = "worker.resources.requests.memory"
    value = "64Mi"
  }
  set {
    name  = "worker.resources.limits.cpu"
    value = "200m"
  }
  set {
    name  = "worker.resources.limits.memory"
    value = "128Mi"
  }

  set {
    name  = "gc.resources.requests.cpu"
    value = "25m"
  }
  set {
    name  = "gc.resources.requests.memory"
    value = "32Mi"
  }
  set {
    name  = "gc.resources.limits.cpu"
    value = "100m"
  }
  set {
    name  = "gc.resources.limits.memory"
    value = "64Mi"
  }
}

# 9. Default gp3 StorageClass (EBS CSI Driver)
resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = "gp3"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Delete"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = {
    type      = "gp3"
    encrypted = "true"
  }
}
