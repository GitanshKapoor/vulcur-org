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
3. **Domain & Cloudflare DNS Token (for TLS & Gateway):**
   - Create a Cloudflare API Token (`Zone:DNS:Edit` + `Zone:Zone:Read` for your domain). Pass it to `idp` Terraform via `export TF_VAR_cloudflare_api_token="<YOUR_TOKEN>"` (or a gitignored `secrets.auto.tfvars` file—never commit secrets to `terraform.tfvars`). Terraform creates `vulcur/${ENV}/cloudflare-token` in AWS Secrets Manager and ESO syncs it to `cert-manager`.
   - Update `hostnames:` in `deploy/frontend/overlays/${ENV}/httproute.yaml`, `deploy/frontend/overlays/${ENV}/cert.yaml`, `platform/gateway/prod/vulcur-app/gateway.yaml`, `platform/gateway/prod/idp/gateway.yaml`, and `platform/gateway/prod/idp/routes.yaml` to match your domain.
   - Update `clientCIDRs:` in `platform/gateway/prod/idp/routes.yaml` to your own VPN/office public IP (`/32`) so Envoy Gateway allows you to access the Argo CD, Argo Rollouts, and SonarQube UIs (otherwise you will receive `403`).
4. **Terraform S3 Backend (`backend.tf`):**
   - `prod` is pre-configured with `bucket = "vulcur-app-prod-tfstate"` in `backend.tf`.
   - For `dev` or `uat`, uncomment and set `bucket = "vulcur-app-<env>-tfstate"` in each layer's `backend.tf` (or pass `-backend-config="bucket=${TF_STATE_BUCKET}"` during `terraform init`).

Set your environment variables once:

```sh
export AWS_REGION="us-east-1"
export ENV="prod"   # dev | uat | prod
export ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export TF_STATE_BUCKET="vulcur-app-${ENV}-tfstate"
export TF_VAR_state_bucket="${TF_STATE_BUCKET}"
```

---

## Step 1: Create the S3 State Buckets

```sh
aws s3 mb "s3://${TF_STATE_BUCKET}" --region "${AWS_REGION}"
aws s3api put-bucket-versioning \
  --bucket "${TF_STATE_BUCKET}" \
  --versioning-configuration Status=Enabled

aws s3 mb "s3://vulcur-idp-${ENV}-tfstate" --region "${AWS_REGION}"
aws s3api put-bucket-versioning \
  --bucket "vulcur-idp-${ENV}-tfstate" \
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
export TF_VAR_cloudflare_api_token="<YOUR_CLOUDFLARE_API_TOKEN>"

aws eks update-kubeconfig --region "${AWS_REGION}" --name "vulcur-${ENV}-use1-01"
kubectl get nodes

cd ../../../../../idp/environments/prod
terraform init
terraform apply --auto-approve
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

## Step 6: Deploy with Argo CD (App of Apps)

```sh
kubectl apply -f "platform/argocd/${ENV}/root-app.yaml"
kubectl get applications -n argocd
kubectl get pods -A | grep "vulcur-${ENV}-"
kubectl get pods -n sonarqube
kubectl get validatingadmissionpolicy
kubectl get externalsecret -A
kubectl get certificate -A
```

Get the two Gateway NLB endpoints for your Cloudflare DNS records (`vulcur-gateway` for the storefront, `vulcur-idp-gateway` for Argo CD, Rollouts, and SonarQube — both **DNS only** CNAMEs) and the IDP UI credentials:

```sh
kubectl get gateway -n gateway-system

# Argo CD (user: admin)
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d && echo

# SonarQube default initial login: admin / admin (change on first login)
# Argo Rollouts Dashboard: no separate login (protected by Gateway SecurityPolicy VPN IP)
```

---

## Step 7: Deploy CI Runners VPC, Transit Gateway & Multi-Cluster ARC

1. Configure `terraform.tfvars` in `infrastructure/terraform/idp/environments/prod-runners/` (from `terraform.tfvars.example`) with your VPN CIDR and `github_runner_token` (stored in AWS Secrets Manager as `vulcur/prod/github-runner` and synced via ESO + EKS Pod Identity), then apply:

```sh
cd infrastructure/terraform/idp/environments/prod-runners
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform apply
```

2. Register `vulcur-prod-runners-01` with Prod's Argo CD so `runners-eso-prod`, `runners-eso-config-prod`, `runners-arc-controller-prod`, and `runners-arc-scale-set-prod` deploy over the Transit Gateway:

```sh
aws eks update-kubeconfig --region "${AWS_REGION}" --name vulcur-prod-runners-01 --alias vulcur-prod-runners-01
argocd login argocd-prod-utils.gikops.site --username admin --password "<ARGOCD_PASSWORD>"
argocd cluster add vulcur-prod-runners-01 --name vulcur-prod-runners-01 --yes
```

3. Set the GitHub Actions Secrets (`SONAR_TOKEN` from SonarQube and `SONAR_HOST_URL=https://sast.vulcur.internal`, resolved via the `vulcur.internal` Route 53 Private Hosted Zone over Transit Gateway):

```sh
gh secret set SONAR_TOKEN --repo GitanshKapoor/vulcur-org
gh secret set SONAR_HOST_URL --repo GitanshKapoor/vulcur-org --body "https://sast.vulcur.internal"
```
