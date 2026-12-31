# Internal Developer Platform (`infrastructure/terraform/idp/`)

Dedicated platform/DevOps layer for cluster add-ons and GitOps tooling (Argo CD, Argo Rollouts, External Secrets Operator, Velero, cert-manager, AWS Gateway API Controller), structured with a shared module and per-environment isolated S3 state files.

## Structure

```text
infrastructure/terraform/idp/
├── README.md
├── modules/
│   └── idp/             # Shared IDP Helm + Pod Identity module
└── environments/
    ├── dev/             # State key: vulcur/dev/idp.tfstate
    ├── uat/             # State key: vulcur/uat/idp.tfstate
    └── prod/            # State key: vulcur/prod/idp.tfstate
```

## Usage (`dev`, `uat`, `prod`)

```sh
export ENV="prod"   # dev | uat | prod
cd infrastructure/terraform/idp/environments/${ENV}
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform plan
terraform apply
```
