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

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones / subnets per tier"
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = "Whether to provision NAT Gateway(s)"
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Use 1 shared NAT Gateway (true) or 1 per AZ (false)"
  type        = bool
  default     = true
}

variable "vpn_cidrs" {
  description = "Constant VPN IP/CIDR(s) allowed into the locked VPC"
  type        = list(string)
  default     = []
}
