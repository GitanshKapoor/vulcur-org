variable "project_name" {
  description = "Project name prefix"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, uat, prod)"
  type        = string
}

variable "services" {
  description = "List of microservice names to create ECR repositories for"
  type        = list(string)
  default = [
    "adservice",
    "cartservice",
    "checkoutservice",
    "currencyservice",
    "emailservice",
    "frontend",
    "loadgenerator",
    "paymentservice",
    "productcatalogservice",
    "recommendationservice",
    "shippingservice",
  ]
}

variable "image_tag_mutability" {
  description = "Tag mutability setting (IMMUTABLE recommended for GitOps/Image Updater)"
  type        = string
  default     = "IMMUTABLE"
}

variable "max_image_count" {
  description = "Maximum number of images to retain per repository"
  type        = number
  default     = 15
}

variable "force_delete" {
  description = "Allow deleting repository even when images exist (true for dev/uat, false for prod)"
  type        = bool
  default     = false
}
