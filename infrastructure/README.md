# Infrastructure (`infrastructure/`)

Terraform infrastructure-as-code for **Vulcur Org**, separated into two ownership domains with isolated S3 state files:

1. **[`vulcur-app/`](./terraform/vulcur-app)** — Core AWS infrastructure (`networking`, `iam`, `ecr`, `db`, `compute`) across `dev`, `uat`, and `prod`.
2. **[`idp/`](./terraform/idp)** — DevOps & Platform add-ons (`Argo CD`, `Argo Rollouts`, `Argo CD Image Updater`, `External Secrets Operator`, `Velero`, `cert-manager`, `AWS Gateway API Controller`).

## Directory Structure

```text
infrastructure/
├── README.md
└── terraform/
    ├── vulcur-app/
    │   ├── modules/
    │   │   ├── networking/      # VPC, public/private subnets, IGW, NAT, locked SG
    │   │   ├── iam/             # GitHub OIDC, EKS roles, least-privilege ESO & Velero roles
    │   │   ├── ecr/             # Immutable ECR repos + lifecycle policies for 11 services
    │   │   ├── db/              # Aurora PostgreSQL cluster + Secrets Manager secret
    │   │   └── compute/         # EKS 1.31 cluster (us-east-1), node group, add-ons, Pod Identity
    │   └── environments/
    │       ├── dev/             # networking, iam, ecr, db, compute
    │       ├── uat/             # networking, iam, ecr, db, compute
    │       └── prod/            # networking, iam, ecr, db, compute
    └── idp/                     # Platform add-ons (state key: vulcur/<env>/idp.tfstate)
```

## 1. Prerequisites: Create the S3 State Bucket

Create the Terraform state bucket once before running `terraform init`:

```sh
export AWS_REGION="us-east-1"
export TF_STATE_BUCKET="<your-unique-state-bucket>"
export TF_VAR_state_bucket="$TF_STATE_BUCKET"

aws s3 mb "s3://${TF_STATE_BUCKET}" --region "$AWS_REGION"
aws s3api put-bucket-versioning \
  --bucket "$TF_STATE_BUCKET" \
  --versioning-configuration Status=Enabled
```

## 2. Deploy an Environment (`dev`, `uat`, or `prod`)

Set `TARGET_ENV` to `dev`, `uat`, or `prod` and apply the layers in order:

```sh
export TARGET_ENV="dev"   # change to "uat" or "prod"

for layer in networking iam ecr db compute; do
  echo "=== Deploying ${TARGET_ENV}/${layer} ==="
  terraform -chdir="infrastructure/terraform/vulcur-app/environments/${TARGET_ENV}/${layer}" \
    init -backend-config="bucket=${TF_STATE_BUCKET}"
  terraform -chdir="infrastructure/terraform/vulcur-app/environments/${TARGET_ENV}/${layer}" \
    apply -auto-approve
done
```

### Deploy Platform Add-ons (`idp/`)

Once `compute` is up for your target environment:

```sh
terraform -chdir="infrastructure/terraform/idp" \
  init -backend-config="bucket=${TF_STATE_BUCKET}" -backend-config="key=vulcur/${TARGET_ENV}/idp.tfstate"

terraform -chdir="infrastructure/terraform/idp" \
  apply -var="environment=${TARGET_ENV}"
```

> **Note:** On `dev`/`uat`/`prod`, if you want to restrict VPN access to the VPC or EKS API, set `vpn_cidrs` in `networking/terraform.tfvars` (and `public_access_cidrs` in `compute/terraform.tfvars` if enabling public API access).
