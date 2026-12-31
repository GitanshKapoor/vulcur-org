provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Layer       = "idp"
    }
  }
}

# Uncomment once 04-compute outputs (cluster_name, cluster_endpoint, cluster_certificate_authority_data) are defined:
# data "aws_eks_cluster_auth" "cluster" {
#   name = data.terraform_remote_state.compute.outputs.cluster_name
# }
#
# provider "kubernetes" {
#   host                   = data.terraform_remote_state.compute.outputs.cluster_endpoint
#   cluster_ca_certificate = base64decode(data.terraform_remote_state.compute.outputs.cluster_certificate_authority_data)
#   token                  = data.aws_eks_cluster_auth.cluster.token
# }
#
# provider "helm" {
#   kubernetes {
#     host                   = data.terraform_remote_state.compute.outputs.cluster_endpoint
#     cluster_ca_certificate = base64decode(data.terraform_remote_state.compute.outputs.cluster_certificate_authority_data)
#     token                  = data.aws_eks_cluster_auth.cluster.token
#   }
# }
