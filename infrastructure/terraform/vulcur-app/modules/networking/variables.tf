variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, uat, prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones / subnets per tier to create"
  type        = number
  default     = 2
}

variable "subnet_newbits" {
  description = "Number of bits to add to VPC CIDR for each subnet (4 on /16 gives /20 = 4,096 IPs)"
  type        = number
  default     = 4
}

variable "enable_nat_gateway" {
  description = "Whether to provision NAT Gateway(s) for outbound internet access from private subnets"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use a single shared NAT Gateway (cost-saving for dev/uat) vs. one per AZ (HA for prod)"
  type        = bool
  default     = true
}

variable "vpn_cidrs" {
  description = "Constant VPN CIDR(s) (e.g. [\"203.0.113.10/32\"]) allowed to access internal VPC resources"
  type        = list(string)
  default     = []
}
