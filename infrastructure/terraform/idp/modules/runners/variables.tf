variable "aws_region" {
  type = string
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "runner_vpc_cidr" {
  description = "CIDR block for the dedicated CI runners VPC (must not overlap with Prod VPC)"
  type        = string
  default     = "10.30.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
}

variable "prod_vpc_id" {
  description = "Prod VPC ID to attach to the Transit Gateway"
  type        = string
}

variable "prod_vpc_cidr" {
  description = "Prod VPC CIDR block to route over the Transit Gateway"
  type        = string
}

variable "prod_private_subnet_ids" {
  description = "Prod VPC private subnet IDs for the Transit Gateway attachment"
  type        = list(string)
}

variable "prod_private_route_table_ids" {
  description = "Prod VPC private route table IDs to receive routes to the Runner VPC"
  type        = list(string)
}

variable "prod_nat_gateway_ids" {
  description = "Prod VPC NAT Gateway IDs (their public IPs are allowed on Runner EKS API)"
  type        = list(string)
  default     = []
}

variable "prod_cluster_security_group_id" {
  description = "Prod EKS cluster security group ID (allowed to receive SonarQube traffic from Runner VPC)"
  type        = string
}

variable "kubernetes_version" {
  type    = string
  default = "1.31"
}

variable "public_access_cidrs" {
  type    = list(string)
  default = ["106.219.167.102/32"]
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 1
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "github_runner_token" {
  description = "Optional GitHub PAT to populate vulcur/prod/github-runner in Secrets Manager (set via TF_VAR_github_runner_token)"
  type        = string
  default     = ""
  sensitive   = true
}
