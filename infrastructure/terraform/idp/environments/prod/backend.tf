terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }

  backend "s3" {
    bucket       = "vulcur-app-prod-tfstate"
    key          = "vulcur/prod/idp.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
