data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/dev/networking.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "iam" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/dev/iam.tfstate"
    region = var.aws_region
  }
}

# Uncomment once 01-networking and 02-iam outputs are defined:
# module "compute" {
#   source = "../../../modules/compute"
#
#   project_name         = var.project_name
#   environment          = var.environment
#   vpc_id               = data.terraform_remote_state.networking.outputs.vpc_id
#   private_subnet_ids   = data.terraform_remote_state.networking.outputs.private_subnet_ids
#   eks_cluster_role_arn = data.terraform_remote_state.iam.outputs.eks_cluster_role_arn
#   eks_node_role_arn    = data.terraform_remote_state.iam.outputs.eks_node_role_arn
# }
