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
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "state_bucket" {
  description = "S3 bucket holding upstream Terraform state"
  type        = string
  default     = "REPLACE_WITH_YOUR_TF_STATE_BUCKET"
}

variable "argocd_chart_version" {
  description = "Helm chart version for Argo CD"
  type        = string
  default     = "7.7.10"
}

variable "eso_chart_version" {
  description = "Helm chart version for External Secrets Operator"
  type        = string
  default     = "0.12.1"
}

variable "velero_chart_version" {
  description = "Helm chart version for Velero"
  type        = string
  default     = "8.1.0"
}
