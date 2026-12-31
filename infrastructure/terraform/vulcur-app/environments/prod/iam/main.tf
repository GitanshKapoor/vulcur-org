module "iam" {
  source = "../../../modules/iam"

  project_name                = var.project_name
  environment                 = var.environment
  aws_region                  = var.aws_region
  state_bucket                = var.state_bucket
  github_repo                 = var.github_repo
  create_github_oidc_provider = var.create_github_oidc_provider
  github_oidc_provider_arn    = var.github_oidc_provider_arn
}
