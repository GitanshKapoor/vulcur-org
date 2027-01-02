terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket       = "vulcur-idp-prod-tfstate"
    key          = "vulcur/prod/runners.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
