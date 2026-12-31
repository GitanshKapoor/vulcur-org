variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "velero_role_arn" {
  type = string
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token (Zone:DNS:Edit) stored in AWS Secrets Manager for cert-manager DNS-01"
  type        = string
  default     = ""
  sensitive   = true
}

variable "argocd_chart_version" {
  type    = string
  default = "7.7.10"
}

variable "argo_rollouts_chart_version" {
  type    = string
  default = "2.38.0"
}

variable "eso_chart_version" {
  type    = string
  default = "0.12.1"
}

variable "cert_manager_chart_version" {
  type    = string
  default = "1.16.2"
}

variable "velero_chart_version" {
  type    = string
  default = "8.1.0"
}

variable "envoy_gateway_chart_version" {
  type    = string
  default = "v1.3.0"
}

variable "metrics_server_chart_version" {
  type    = string
  default = "3.12.2"
}
