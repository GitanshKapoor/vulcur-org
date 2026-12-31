variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, uat, prod)"
  type        = string
}

variable "aws_region" {
  description = "AWS region for scoped IAM policies"
  type        = string
  default     = "us-east-1"
}

variable "state_bucket" {
  description = "S3 bucket holding Terraform state (for least-privilege GitHub OIDC policy)"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository in owner/repo format for OIDC trust condition"
  type        = string
  default     = "GitanshKapoor/vulcur-org"
}

variable "create_github_oidc_provider" {
  description = "Create the GitHub OIDC provider (true once per AWS account, false if reusing existing)"
  type        = bool
  default     = true
}

variable "github_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN when create_github_oidc_provider = false"
  type        = string
  default     = ""
}
