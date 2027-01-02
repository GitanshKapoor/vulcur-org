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

variable "cluster_suffix" {
  description = "Cluster identifier suffix (supports multi-cluster HA in prod)"
  type        = string
  default     = "use1-01"
}

variable "kubernetes_version" {
  type    = string
  default = "1.31"
}

variable "endpoint_public_access" {
  type    = bool
  default = true
}

variable "public_access_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "node_capacity_type" {
  type    = string
  default = "ON_DEMAND"
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "enable_idp_node_group" {
  type    = bool
  default = true
}

variable "idp_node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "idp_node_desired_size" {
  type    = number
  default = 2
}

variable "idp_node_min_size" {
  type    = number
  default = 1
}

variable "idp_node_max_size" {
  type    = number
  default = 4
}
