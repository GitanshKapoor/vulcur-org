variable "aws_region" {
  description = "AWS region for deploying resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name prefix for resource naming and tags"
  type        = string
  default     = "vulcur"
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "vpn_cidrs" {
  description = "Constant VPN IP/CIDR(s) allowed into the locked VPC (e.g. [\"<YOUR_VPN_IP>/32\"])"
  type        = list(string)
  default     = []
}
