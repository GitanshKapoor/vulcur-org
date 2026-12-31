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
    bucket       = "REPLACE_WITH_YOUR_TF_STATE_BUCKET"
    key          = "vulcur/dev/idp.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
