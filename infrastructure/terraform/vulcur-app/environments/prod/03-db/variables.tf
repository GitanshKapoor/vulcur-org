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
  default = "dev"
}

variable "state_bucket" {
  description = "S3 bucket holding upstream remote state"
  type        = string
  default     = "REPLACE_WITH_YOUR_TF_STATE_BUCKET"
}
