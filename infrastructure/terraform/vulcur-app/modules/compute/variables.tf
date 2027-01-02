variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, uat, prod)"
  type        = string
}

variable "cluster_suffix" {
  description = "Unique cluster suffix (e.g. use1-01) to support multi-cluster HA in prod"
  type        = string
  default     = "use1-01"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
  default     = "1.31"
}

variable "vpc_id" {
  description = "VPC ID from networking layer"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS control plane and worker nodes"
  type        = list(string)
}

variable "additional_security_group_ids" {
  description = "Additional security group IDs to attach to EKS control plane"
  type        = list(string)
  default     = []
}

variable "eks_cluster_role_arn" {
  description = "IAM role ARN for EKS control plane"
  type        = string
}

variable "eks_node_role_arn" {
  description = "IAM role ARN for EKS worker nodes"
  type        = string
}

variable "ebs_csi_role_arn" {
  description = "Pod Identity IAM role ARN for EBS CSI driver"
  type        = string
  default     = ""
}

variable "eso_role_arn" {
  description = "Pod Identity IAM role ARN for External Secrets Operator"
  type        = string
  default     = ""
}

variable "endpoint_public_access" {
  description = "Enable public EKS API endpoint (restrict with public_access_cidrs in prod)"
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public EKS API endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enabled_cluster_log_types" {
  description = "EKS control plane log types to enable"
  type        = list(string)
  default     = ["api", "audit", "authenticator"]
}

variable "node_instance_types" {
  description = "EC2 instance types for the managed node group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_ami_type" {
  description = "EKS node group AMI type (AL2023_x86_64_STANDARD for EKS 1.31+)"
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "node_capacity_type" {
  description = "Capacity type (ON_DEMAND or SPOT)"
  type        = string
  default     = "ON_DEMAND"
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "enable_idp_node_group" {
  description = "Create a dedicated tainted node group (workload=idp:NoSchedule) for IDP tools"
  type        = bool
  default     = true
}

variable "idp_node_instance_types" {
  description = "EC2 instance types for the tainted IDP node group"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "idp_node_desired_size" {
  type    = number
  default = 2
}

variable "idp_node_min_size" {
  type    = number
  default = 1
}

variable "idp_node_max_size" {
  type    = number
  default = 4
}
