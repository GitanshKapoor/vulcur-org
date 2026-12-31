data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/dev/networking.tfstate"
    region = var.aws_region
  }
}

# Uncomment once 01-networking outputs are defined:
# module "db" {
#   source = "../../../modules/db"
#
#   project_name        = var.project_name
#   environment         = var.environment
#   vpc_id              = data.terraform_remote_state.networking.outputs.vpc_id
#   db_subnet_ids       = data.terraform_remote_state.networking.outputs.db_subnet_ids
#   allowed_cidr_blocks = data.terraform_remote_state.networking.outputs.private_subnet_cidrs
# }
