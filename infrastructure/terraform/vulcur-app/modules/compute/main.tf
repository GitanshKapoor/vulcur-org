locals {
  cluster_name = "${var.project_name}-${var.environment}-${var.cluster_suffix}"
}

resource "aws_eks_cluster" "this" {
  name     = local.cluster_name
  version  = var.kubernetes_version
  role_arn = var.eks_cluster_role_arn

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    security_group_ids      = var.additional_security_group_ids
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.endpoint_public_access ? var.public_access_cidrs : []
  }

  enabled_cluster_log_types = var.enabled_cluster_log_types

  tags = {
    Name        = local.cluster_name
    Environment = var.environment
  }
}

# Managed Node Group in private subnets
resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${local.cluster_name}-ng"
  node_role_arn   = var.eks_node_role_arn
  subnet_ids      = var.private_subnet_ids

  ami_type       = var.node_ami_type
  instance_types = var.node_instance_types
  capacity_type  = var.node_capacity_type

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    workload = "app"
  }

  taint {
    key    = "workload"
    value  = "app"
    effect = "NO_SCHEDULE"
  }

  tags = {
    Name = "${local.cluster_name}-ng"
  }
}

# Dedicated Tainted Node Group for IDP tools (blocks prod app pods from scheduling here)
resource "aws_eks_node_group" "idp" {
  count = var.enable_idp_node_group ? 1 : 0

  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${local.cluster_name}-idp-ng"
  node_role_arn   = var.eks_node_role_arn
  subnet_ids      = var.private_subnet_ids

  ami_type       = var.node_ami_type
  instance_types = var.idp_node_instance_types
  capacity_type  = var.node_capacity_type

  scaling_config {
    desired_size = var.idp_node_desired_size
    min_size     = var.idp_node_min_size
    max_size     = var.idp_node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    workload = "idp"
  }

  taint {
    key    = "workload"
    value  = "idp"
    effect = "NO_SCHEDULE"
  }

  tags = {
    Name = "${local.cluster_name}-idp-ng"
  }
}

# Core EKS Add-ons
resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "vpc-cni"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "coredns" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "coredns"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.default]
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "kube-proxy"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "eks-pod-identity-agent"
  resolve_conflicts_on_update = "OVERWRITE"
}

resource "aws_eks_addon" "ebs_csi" {
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = "aws-ebs-csi-driver"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [
    aws_eks_node_group.default,
    aws_eks_addon.pod_identity_agent
  ]
}

resource "aws_eks_pod_identity_association" "ebs_csi" {
  count = var.ebs_csi_role_arn != "" ? 1 : 0

  cluster_name    = aws_eks_cluster.this.name
  namespace       = "kube-system"
  service_account = "ebs-csi-controller-sa"
  role_arn        = var.ebs_csi_role_arn
}

resource "aws_eks_pod_identity_association" "eso" {
  count = var.eso_role_arn != "" ? 1 : 0

  cluster_name    = aws_eks_cluster.this.name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = var.eso_role_arn
}
