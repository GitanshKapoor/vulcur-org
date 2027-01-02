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
  description = "S3 bucket holding upstream vulcur-app Terraform state"
  type        = string
  default     = "vulcur-app-prod-tfstate"
}

variable "runner_vpc_cidr" {
  type    = string
  default = "10.30.0.0/16"
}

variable "public_access_cidrs" {
  type    = list(string)
  default = ["106.219.167.102/32"]
}
