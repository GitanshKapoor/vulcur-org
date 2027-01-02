# ── IAM Roles for Runner EKS Cluster ─────────────────────────────────────────
data "aws_caller_identity" "current" {}

data "aws_nat_gateway" "prod" {
  for_each = toset(var.prod_nat_gateway_ids)
  id       = each.value
}

locals {
  runner_public_access_cidrs = distinct(concat(
    var.public_access_cidrs,
    [for ngw in data.aws_nat_gateway.prod : "${ngw.public_ip}/32"]
  ))
}

data "aws_iam_policy_document" "eks_cluster_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_cluster" {
  name               = "${local.cluster_name}-cluster-role"
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_assume.json
}

resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

data "aws_iam_policy_document" "eks_node_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_node" {
  name               = "${local.cluster_name}-node-role"
  assume_role_policy = data.aws_iam_policy_document.eks_node_assume.json
}

resource "aws_iam_role_policy_attachment" "eks_worker_node" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_cni" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "ecr_read" {
  role       = aws_iam_role.eks_node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# ── Runner EKS Cluster ───────────────────────────────────────────────────────
resource "aws_eks_cluster" "runners" {
  name     = local.cluster_name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.eks_cluster.arn

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  vpc_config {
    subnet_ids              = aws_subnet.private[*].id
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = local.runner_public_access_cidrs
  }

  depends_on = [aws_iam_role_policy_attachment.eks_cluster_policy]

  tags = {
    Name = local.cluster_name
  }
}

# Allow Prod VPC (Argo CD) to reach the Runner EKS private API endpoint over TGW
resource "aws_security_group_rule" "prod_to_runner_eks_api" {
  type              = "ingress"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = [var.prod_vpc_cidr]
  security_group_id = aws_eks_cluster.runners.vpc_config[0].cluster_security_group_id
  description       = "Allow Prod VPC (Argo CD) to reach Runner EKS API over Transit Gateway"
}

# Allow Runner VPC (10.30.0.0/16) to reach internal IDP Gateway / Envoy targets in Prod EKS over Transit Gateway
resource "aws_security_group_rule" "runner_to_prod_sonarqube" {
  type              = "ingress"
  from_port         = 10000
  to_port           = 10500
  protocol          = "tcp"
  cidr_blocks       = [var.runner_vpc_cidr]
  security_group_id = var.prod_cluster_security_group_id
  description       = "Allow Runner VPC to reach internal Envoy Gateway NLB targets over Transit Gateway"
}

resource "aws_eks_node_group" "runners" {
  cluster_name    = aws_eks_cluster.runners.name
  node_group_name = "${local.cluster_name}-ng"
  node_role_arn   = aws_iam_role.eks_node.arn
  subnet_ids      = aws_subnet.private[*].id

  ami_type       = "AL2023_x86_64_STANDARD"
  instance_types = var.node_instance_types
  capacity_type  = "ON_DEMAND"

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node,
    aws_iam_role_policy_attachment.eks_cni,
    aws_iam_role_policy_attachment.ecr_read,
  ]

  tags = {
    Name = "${local.cluster_name}-ng"
  }
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = aws_eks_cluster.runners.name
  addon_name                  = "vpc-cni"
  resolve_conflicts_on_update = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.runners]
}

resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.runners.name
  addon_name                  = "coredns"
  resolve_conflicts_on_update = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.runners]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name                = aws_eks_cluster.runners.name
  addon_name                  = "kube-proxy"
  resolve_conflicts_on_update = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.runners]
}

resource "aws_eks_addon" "pod_identity" {
  cluster_name                = aws_eks_cluster.runners.name
  addon_name                  = "eks-pod-identity-agent"
  resolve_conflicts_on_update = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.runners]
}

# ── EKS Pod Identity for External Secrets Operator (Runner Cluster) ──────────
data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eso" {
  name               = "${local.cluster_name}-eso-role"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

resource "aws_iam_role_policy" "eso_secrets" {
  name = "${local.cluster_name}-eso-secrets"
  role = aws_iam_role.eso.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = "arn:aws:secretsmanager:${var.aws_region}:${data.aws_caller_identity.current.account_id}:secret:${var.project_name}/${var.environment}/*"
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "eso" {
  cluster_name    = aws_eks_cluster.runners.name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.eso.arn
  depends_on      = [aws_eks_addon.pod_identity]
}
