variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID from networking layer"
  type        = string
}

variable "db_subnet_ids" {
  description = "Isolated DB subnet IDs from networking layer"
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to reach PostgreSQL port 5432"
  type        = list(string)
}
