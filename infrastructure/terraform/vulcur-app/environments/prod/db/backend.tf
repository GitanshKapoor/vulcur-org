terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "s3" {
    bucket       = "vulcur-app-prod-tfstate" ## Prod S3 state bucket (replace if using your own)
    key          = "vulcur/prod/db.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
