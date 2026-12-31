# Internal Developer Platform (`infrastructure/terraform/idp/`)

Dedicated platform/DevOps layer for cluster add-ons and GitOps tooling (Argo CD, External Secrets Operator, Velero, Gateway API / Ingress controllers, and observability).

## Structure

```text
infrastructure/terraform/idp/
├── README.md
├── backend.tf                 # State key: vulcur/dev/idp.tfstate
├── providers.tf               # AWS, Kubernetes, and Helm providers (wired to EKS)
├── variables.tf               # Platform component versions and toggles
├── main.tf                    # Argo CD, ESO, Velero, Gateway controller, etc.
├── outputs.tf                 # Argo CD URL / namespace / platform outputs
└── terraform.tfvars.example   # Example platform configuration
```

## Dependencies

This layer reads the EKS cluster outputs (`cluster_name`, `cluster_endpoint`, `cluster_certificate_authority_data`) from `infrastructure/terraform/vulcur-app/environments/dev/04-compute` via `terraform_remote_state`.

## Usage

```sh
cd infrastructure/terraform/idp
terraform init
terraform plan
terraform apply
```
