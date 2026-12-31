variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, uat, prod)"
  type        = string
}

variable "db_suffix" {
  description = "Cluster suffix (e.g. primary, cart, catalog) to support per-service DB segregation in prod"
  type        = string
  default     = "primary"
}

variable "vpc_id" {
  description = "VPC ID from networking layer"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for DB subnet group"
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to reach PostgreSQL port 5432"
  type        = list(string)
}

variable "engine_version" {
  description = "Aurora PostgreSQL engine version (leave empty to use AWS default)"
  type        = string
  default     = ""
}

variable "db_name" {
  description = "Initial database name"
  type        = string
  default     = "vulcur"
}

variable "master_username" {
  description = "Master database username"
  type        = string
  default     = "postgres"
}

variable "master_password" {
  description = "Optional master database password (auto-generated if empty)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "instance_count" {
  description = "Number of Aurora instances (1 for dev/uat, 2+ for prod writer+reader HA)"
  type        = number
  default     = 1
}

variable "instance_class" {
  description = "Aurora instance class"
  type        = string
  default     = "db.t4g.medium"
}

variable "backup_retention_period" {
  description = "Days to retain automated backups"
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Enable deletion protection (true for prod)"
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot on destroy (false for prod)"
  type        = bool
  default     = true
}

variable "apply_immediately" {
  description = "Apply modifications immediately"
  type        = bool
  default     = false
}
