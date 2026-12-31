data "terraform_remote_state" "networking" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "vulcur/prod/networking.tfstate"
    region = var.aws_region
  }
}

module "db" {
  source = "../../../modules/db"

  project_name            = var.project_name
  environment             = var.environment
  db_suffix               = var.db_suffix
  vpc_id                  = data.terraform_remote_state.networking.outputs.vpc_id
  subnet_ids              = data.terraform_remote_state.networking.outputs.private_subnet_ids
  allowed_cidr_blocks     = data.terraform_remote_state.networking.outputs.private_subnet_cidrs
  engine_version          = var.engine_version
  db_name                 = var.db_name
  master_password         = var.master_password
  instance_count          = var.instance_count
  instance_class          = var.instance_class
  backup_retention_period = var.backup_retention_period
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = var.skip_final_snapshot
  apply_immediately       = var.apply_immediately
}

# Optional: For strict per-service DB segregation in prod, instantiate a second cluster:
# module "db_catalog" {
#   source = "../../../modules/db"
#   project_name            = var.project_name
#   environment             = var.environment
#   db_suffix               = "catalog"
#   vpc_id                  = data.terraform_remote_state.networking.outputs.vpc_id
#   subnet_ids              = data.terraform_remote_state.networking.outputs.private_subnet_ids
#   allowed_cidr_blocks     = data.terraform_remote_state.networking.outputs.private_subnet_cidrs
#   db_name                 = "catalog"
#   instance_count          = var.instance_count
#   instance_class          = var.instance_class
#   backup_retention_period = var.backup_retention_period
#   deletion_protection     = var.deletion_protection
#   skip_final_snapshot     = var.skip_final_snapshot
# }
