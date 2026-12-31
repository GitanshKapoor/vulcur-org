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

# 1. Argo CD (GitOps CD)
resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = "argocd"
  create_namespace = true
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
    helm_release.aws_gateway_controller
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

# 6. AWS Gateway API Controller (native AWS Gateway API via VPC Lattice)
resource "aws_iam_role" "aws_gateway_controller" {
  name               = "${var.project_name}-${var.environment}-aws-gateway-controller-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy_attachment" "aws_gateway_controller" {
  role       = aws_iam_role.aws_gateway_controller.name
  policy_arn = "arn:aws:iam::aws:policy/VPCLatticeFullAccess"
}

resource "aws_eks_pod_identity_association" "aws_gateway_controller" {
  cluster_name    = var.cluster_name
  namespace       = "aws-application-networking-system"
  service_account = "gateway-api-controller"
  role_arn        = aws_iam_role.aws_gateway_controller.arn
}

resource "helm_release" "aws_gateway_controller" {
  name             = "aws-gateway-controller"
  repository       = "oci://public.ecr.aws/aws-application-networking-k8s"
  chart            = "aws-gateway-controller-chart"
  version          = var.aws_gateway_controller_chart_version != "" ? var.aws_gateway_controller_chart_version : null
  namespace        = "aws-application-networking-system"
  create_namespace = true

  set {
    name  = "awsRegion"
    value = var.aws_region
  }

  set {
    name  = "awsAccountId"
    value = data.aws_caller_identity.current.account_id
  }

  set {
    name  = "serviceAccount.name"
    value = "gateway-api-controller"
  }

  set {
    name  = "clusterName"
    value = var.cluster_name
  }

  set {
    name  = "clusterVpcId"
    value = var.vpc_id
  }

  depends_on = [aws_eks_pod_identity_association.aws_gateway_controller]
}
