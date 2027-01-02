data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/prod/networking.tfstate"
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

module "runners" {
  source = "../../modules/runners"

  aws_region                     = var.aws_region
  project_name                   = var.project_name
  environment                    = var.environment
  runner_vpc_cidr                = var.runner_vpc_cidr
  prod_vpc_id                    = data.terraform_remote_state.networking.outputs.vpc_id
  prod_vpc_cidr                  = data.terraform_remote_state.networking.outputs.vpc_cidr_block
  prod_private_subnet_ids        = data.terraform_remote_state.networking.outputs.private_subnet_ids
  prod_private_route_table_ids   = data.terraform_remote_state.networking.outputs.private_route_table_ids
  prod_nat_gateway_ids           = data.terraform_remote_state.networking.outputs.nat_gateway_ids
  prod_cluster_security_group_id = data.terraform_remote_state.compute.outputs.cluster_security_group_id
  public_access_cidrs            = var.public_access_cidrs
  github_runner_token            = var.github_runner_token
}
