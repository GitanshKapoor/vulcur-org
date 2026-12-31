# Infrastructure (`infrastructure/`)

Terraform infrastructure-as-code for **Vulcur Org**, separated into two ownership domains with isolated S3 state files:

1. **[`vulcur-app/`](./terraform/vulcur-app)** — Core AWS infrastructure for the application (VPC networking, IAM & OIDC, ECR, Aurora PostgreSQL, EKS compute).
2. **[`idp/`](./terraform/idp)** — DevOps & Platform engineering layer (Argo CD, Argo Rollouts, Argo CD Image Updater, External Secrets Operator, Velero, cert-manager, AWS Gateway API Controller).

## Directory Structure

```text
infrastructure/
├── README.md
└── terraform/
    ├── vulcur-app/              # Application cloud infrastructure
    │   ├── modules/
    │   │   ├── networking/      # VPC, private/public subnets, IGW, NAT, locked SG
    │   │   ├── iam/             # GitHub OIDC, EKS roles, Pod Identity (ESO, Velero, EBS CSI)
    │   │   ├── ecr/             # Immutable ECR repositories for all 11 microservices
    │   │   ├── db/              # Aurora PostgreSQL + Secrets Manager secret
    │   │   └── compute/         # EKS cluster (us-east-1), node group, add-ons, Pod Identity
    │   └── environments/
    │       ├── dev/             # networking, iam, ecr, db, compute
    │       ├── uat/             # networking, iam, ecr, db, compute
    │       └── prod/            # networking, iam, ecr, db, compute
    └── idp/                     # DevOps & Platform layer (state: vulcur/<env>/idp.tfstate)
```

## 1. Prerequisites (Create S3 State Bucket)

Before running `terraform init`, create the S3 bucket for remote state and enable versioning:

```sh
export AWS_REGION="us-east-1"
export TF_STATE_BUCKET="vulcur-tf-state-<your-unique-id>"
export TF_VAR_state_bucket="${TF_STATE_BUCKET}"

aws s3 mb "s3://${TF_STATE_BUCKET}" --region "${AWS_REGION}"
aws s3api put-bucket-versioning \
  --bucket "${TF_STATE_BUCKET}" \
  --versioning-configuration Status=Enabled
```

## 2. Deploy Commands by Environment (`dev`, `uat`, `prod`)

Set the target environment (`dev`, `uat`, or `prod`) and apply each layer in order:

```sh
export ENV="dev"   # change to: uat | prod
```

### Core Infrastructure (`vulcur-app`)

1. **Networking**
   ```sh
   cd infrastructure/terraform/vulcur-app/environments/${ENV}/networking
   terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
   terraform plan
   terraform apply
   ```

2. **IAM & OIDC**
   ```sh
   cd ../iam
   terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
   terraform plan
   terraform apply
   ```

3. **ECR Repositories**
   ```sh
   cd ../ecr
   terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
   terraform plan
   terraform apply
   ```

4. **Aurora PostgreSQL (`db`)**
   ```sh
   cd ../db
   terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
   terraform plan
   terraform apply
   ```

5. **EKS Compute (`compute`)**
   ```sh
   cd ../compute
   terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
   terraform plan
   terraform apply
   ```

### Platform Add-ons (`idp`)

6. **IDP (Argo CD, Rollouts, Image Updater, ESO, Velero, cert-manager, AWS Gateway API Controller)**
   ```sh
   cd ../../../../../idp
   terraform init -reconfigure \
     -backend-config="bucket=${TF_STATE_BUCKET}" \
     -backend-config="key=vulcur/${ENV}/idp.tfstate"
   terraform plan -var="environment=${ENV}"
   terraform apply -var="environment=${ENV}"
   ```
