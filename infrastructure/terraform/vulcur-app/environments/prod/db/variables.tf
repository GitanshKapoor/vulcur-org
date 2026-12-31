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
  description = "S3 bucket holding upstream remote state (set via TF_VAR_state_bucket)"
  type        = string
  default     = "vulcur-app-prod-tfstate"
}

variable "db_suffix" {
  type    = string
  default = "primary"
}

variable "engine_version" {
  type    = string
  default = ""
}

variable "master_password" {
  description = "Master DB password (set via tfvars or TF_VAR_master_password)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "db_name" {
  type    = string
  default = "vulcur"
}

variable "instance_count" {
  type    = number
  default = 1
}

variable "instance_class" {
  type    = string
  default = "db.t4g.medium"
}

variable "backup_retention_period" {
  type    = number
  default = 7
}

variable "deletion_protection" {
  type    = bool
  default = false
}

variable "skip_final_snapshot" {
  type    = bool
  default = true
}

variable "apply_immediately" {
  type    = bool
  default = false
}
