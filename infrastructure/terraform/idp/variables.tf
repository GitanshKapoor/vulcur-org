variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "vulcur"
}

variable "environment" {
  description = "Target environment (dev, uat, prod)"
  type        = string
  default     = "prod"
}

variable "state_bucket" {
  description = "S3 bucket holding upstream Terraform state (set via TF_VAR_state_bucket)"
  type        = string
}

variable "argocd_chart_version" {
  description = "Helm chart version for Argo CD"
  type        = string
  default     = "7.7.10"
}

variable "argo_rollouts_chart_version" {
  description = "Helm chart version for Argo Rollouts"
  type        = string
  default     = "2.38.0"
}

variable "eso_chart_version" {
  description = "Helm chart version for External Secrets Operator"
  type        = string
  default     = "0.12.1"
}

variable "cert_manager_chart_version" {
  description = "Helm chart version for cert-manager"
  type        = string
  default     = "1.16.2"
}

variable "velero_chart_version" {
  description = "Helm chart version for Velero"
  type        = string
  default     = "8.1.0"
}

variable "aws_gateway_controller_chart_version" {
  description = "Helm chart version for AWS Gateway API Controller (VPC Lattice)"
  type        = string
  default     = "1.1.3"
}

variable "argocd_image_updater_chart_version" {
  description = "Helm chart version for Argo CD Image Updater"
  type        = string
  default     = "0.11.0"
}
