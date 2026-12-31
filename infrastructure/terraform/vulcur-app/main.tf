# Root module template (optional single-state entry point calling ./modules/*).
# For isolated per-layer state files, use ./environments/<env>/{networking,iam,db,compute}.

module "networking" {
  source = "./modules/networking"

  project_name = var.project_name
  environment  = var.environment
  vpc_cidr     = var.vpc_cidr
  vpn_cidrs    = var.vpn_cidrs
}

module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# Uncomment once module outputs are defined in ./modules/networking and ./modules/iam:
# module "db" {
#   source = "./modules/db"
#
#   project_name        = var.project_name
#   environment         = var.environment
#   vpc_id              = module.networking.vpc_id
#   db_subnet_ids       = module.networking.db_subnet_ids
#   allowed_cidr_blocks = module.networking.private_subnet_cidrs
# }
#
# module "compute" {
#   source = "./modules/compute"
#
#   project_name         = var.project_name
#   environment          = var.environment
#   vpc_id               = module.networking.vpc_id
#   private_subnet_ids   = module.networking.private_subnet_ids
#   eks_cluster_role_arn = module.iam.eks_cluster_role_arn
#   eks_node_role_arn    = module.iam.eks_node_role_arn
# }
