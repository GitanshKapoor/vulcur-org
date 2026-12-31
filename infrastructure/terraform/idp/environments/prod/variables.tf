variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project_name" {
  type    = string
  default = "vulcur"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "state_bucket" {
  description = "S3 bucket holding upstream Terraform state (set via TF_VAR_state_bucket)"
  type        = string
  default     = "vulcur-app-prod-tfstate"
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token (set via TF_VAR_cloudflare_api_token)"
  type        = string
  default     = ""
  sensitive   = true
}
