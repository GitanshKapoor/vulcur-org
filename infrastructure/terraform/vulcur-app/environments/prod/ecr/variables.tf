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

variable "image_tag_mutability" {
  type    = string
  default = "IMMUTABLE"
}

variable "max_image_count" {
  type    = number
  default = 15
}

variable "force_delete" {
  type    = bool
  default = false
}
