data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/prod/networking.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "iam" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/prod/iam.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "compute" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/prod/compute.tfstate"
    region = var.aws_region
  }
}

module "idp" {
  source = "../../modules/idp"

  aws_region           = var.aws_region
  project_name         = var.project_name
  environment          = var.environment
  cluster_name         = data.terraform_remote_state.compute.outputs.cluster_name
  vpc_id               = data.terraform_remote_state.networking.outputs.vpc_id
  idp_db_subnet_ids    = data.terraform_remote_state.networking.outputs.idp_db_subnet_ids
  private_subnet_cidrs = data.terraform_remote_state.networking.outputs.private_subnet_cidrs
  velero_role_arn      = data.terraform_remote_state.iam.outputs.velero_role_arn
  cloudflare_api_token = var.cloudflare_api_token
}
