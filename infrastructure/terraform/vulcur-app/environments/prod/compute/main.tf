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

module "compute" {
  source = "../../../modules/compute"

  project_name                  = var.project_name
  environment                   = var.environment
  cluster_suffix                = var.cluster_suffix
  kubernetes_version            = var.kubernetes_version
  vpc_id                        = data.terraform_remote_state.networking.outputs.vpc_id
  private_subnet_ids            = data.terraform_remote_state.networking.outputs.private_subnet_ids
  additional_security_group_ids = [data.terraform_remote_state.networking.outputs.vpc_internal_security_group_id]
  eks_cluster_role_arn          = data.terraform_remote_state.iam.outputs.eks_cluster_role_arn
  eks_node_role_arn             = data.terraform_remote_state.iam.outputs.eks_node_role_arn
  ebs_csi_role_arn              = data.terraform_remote_state.iam.outputs.ebs_csi_role_arn
  eso_role_arn                  = data.terraform_remote_state.iam.outputs.eso_role_arn
  endpoint_public_access        = var.endpoint_public_access
  public_access_cidrs           = var.public_access_cidrs
  node_instance_types           = var.node_instance_types
  node_capacity_type            = var.node_capacity_type
  node_desired_size             = var.node_desired_size
  node_min_size                 = var.node_min_size
  node_max_size                 = var.node_max_size
  enable_idp_node_group         = var.enable_idp_node_group
  idp_node_instance_types       = var.idp_node_instance_types
  idp_node_desired_size         = var.idp_node_desired_size
  idp_node_min_size             = var.idp_node_min_size
  idp_node_max_size             = var.idp_node_max_size
}
