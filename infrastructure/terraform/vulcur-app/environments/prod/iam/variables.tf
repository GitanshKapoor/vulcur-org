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
  description = "S3 bucket holding Terraform state (set via TF_VAR_state_bucket)"
  type        = string
  default     = "vulcur-app-prod-tfstate"
}

variable "github_repo" {
  type    = string
  default = "GitanshKapoor/vulcur-org"
}

variable "create_github_oidc_provider" {
  description = "Set false if GitHub OIDC provider already exists in this AWS account"
  type        = bool
  default     = true
}

variable "github_oidc_provider_arn" {
  type    = string
  default = ""
}
