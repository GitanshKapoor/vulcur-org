# Deployment Runbook

Simple step-by-step guide to deploy **Vulcur Org** on AWS (`dev`, `uat`, or `prod`).

---

## Prerequisites

Before you start, make sure you have:

1. **Installed CLI tools:**
   - `aws` (AWS CLI v2, configured via `aws configure` or SSO)
   - `terraform` (`>= 1.10.0`)
   - `kubectl`
   - `helm`
   - `docker` (running locally)
2. **AWS Account & Permissions:**
   - Admin or power-user permissions to create VPC, IAM, ECR, RDS Aurora, EKS, S3, and Secrets Manager resources.
3. **Domain (for TLS & Gateway):**
   - A Route 53 Hosted Zone for your domain (e.g. `gikops.site`) in the same AWS account.

Set your environment variables once:

```sh
export AWS_REGION="us-east-1"
export ENV="prod"   # dev | uat | prod
export ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export TF_STATE_BUCKET="vulcur-app-${ENV}-tfstate"
export TF_VAR_state_bucket="${TF_STATE_BUCKET}"
```

---

## Step 1: Create the S3 State Bucket

```sh
aws s3 mb "s3://${TF_STATE_BUCKET}" --region "${AWS_REGION}"
aws s3api put-bucket-versioning \
  --bucket "${TF_STATE_BUCKET}" \
  --versioning-configuration Status=Enabled
```

---

## Step 2: Deploy Core Infrastructure (Terraform)

Run `terraform init` and `terraform apply` in each folder in order:

```sh
# 1. Networking (VPC, subnets, NAT)
cd infrastructure/terraform/vulcur-app/environments/${ENV}/networking
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply

# 2. IAM & OIDC
cd ../iam
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply

# 3. ECR Repositories
cd ../ecr
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply

# 4. Aurora PostgreSQL
cd ../db
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply

# 5. EKS Cluster & Nodes
cd ../compute
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply
```

---

## Step 3: Connect `kubectl` & Deploy Platform Add-ons (`idp`)

```sh
aws eks update-kubeconfig --region "${AWS_REGION}" --name "vulcur-${ENV}-use1-01"
kubectl get nodes

cd ../../../../../idp/environments/${ENV}
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
terraform apply
```

---

## Step 4: Initialize Aurora Database

Return to the repo root and load the schema + seed products into Aurora:

```sh
cd ../../../../../..
export DB_HOST=$(aws secretsmanager get-secret-value --secret-id "vulcur/${ENV}/aurora-primary" --query SecretString --output text | python3 -c "import sys,json; print(json.load(sys.stdin)['DB_HOST'])")
export DB_PASS=$(aws secretsmanager get-secret-value --secret-id "vulcur/${ENV}/aurora-primary" --query SecretString --output text | python3 -c "import sys,json; print(json.load(sys.stdin)['DB_PASSWORD'])")

kubectl run pg-init --rm -i --restart=Never --image=postgres:16-alpine \
  --env="PGPASSWORD=${DB_PASS}" -- \
  psql "host=${DB_HOST} port=5432 dbname=vulcur user=postgres sslmode=require" < db/aurora-init.sql
```

---

## Step 5: Build & Push Images to ECR

```sh
export ECR_REG="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
aws ecr get-login-password --region "${AWS_REGION}" | docker login --username AWS --password-stdin "${ECR_REG}"

for svc in adservice checkoutservice currencyservice emailservice frontend loadgenerator paymentservice productcatalogservice recommendationservice shippingservice; do
  docker build --platform linux/amd64 -t "${ECR_REG}/vulcur/${ENV}/${svc}:latest" "src/${svc}"
  docker push "${ECR_REG}/vulcur/${ENV}/${svc}:latest"
done

docker build --platform linux/amd64 -t "${ECR_REG}/vulcur/${ENV}/cartservice:latest" src/cartservice/src
docker push "${ECR_REG}/vulcur/${ENV}/cartservice:latest"
```

---

## Step 6: Deploy with Argo CD

```sh
kubectl apply -f "platform/argocd/${ENV}/applications.yaml"
kubectl get applications -n argocd
kubectl get pods -n "vulcur-${ENV}"
```

Get the Gateway endpoint for Route 53 and the initial Argo CD `admin` password:

```sh
kubectl get gateway -n gateway-system
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d && echo
```
