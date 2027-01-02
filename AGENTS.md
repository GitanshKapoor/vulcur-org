# AGENTS.md

Instructions for AI coding agents helping a user deploy, customize, or operate **Vulcur Org**.

## Project Overview

Vulcur Org is a 11-service polyglot gRPC e-commerce platform running on AWS EKS with Amazon Aurora PostgreSQL, provisioned with layered Terraform and delivered via Argo CD GitOps.

### Key Paths

- `src/` — 11 microservices (`adservice`, `cartservice`, `checkoutservice`, `currencyservice`, `emailservice`, `frontend`, `loadgenerator`, `paymentservice`, `productcatalogservice`, `recommendationservice`, `shippingservice`)
- `protos/` — Shared gRPC Protocol Buffer definitions
- `db/aurora-init.sql` — Aurora PostgreSQL schema and idempotent product catalog seed
- `infrastructure/terraform/vulcur-app/` — Core AWS infrastructure (`modules/{networking,iam,ecr,db,compute}` and `environments/{dev,uat,prod}/`)
- `infrastructure/terraform/idp/` — EKS platform operators (`modules/idp` + `environments/prod/`) and dedicated CI Runners stack (`modules/runners` + `environments/prod-runners/`: Runners VPC `10.30.0.0/16`, AWS Transit Gateway + Flow Logs, `vulcur-prod-runners-01` EKS cluster, Route 53 Private Hosted Zone `vulcur.internal`, and `vulcur/prod/github-runner` secret)
- `platform/` — GitOps manifests (`argocd`, `cert-manager`, `eso`, `gateway`, `policies`, `runners`, `sonarqube`, `velero`)
- `deploy/` — Per-service Kustomize manifests (`<service>/base` + `overlays/{dev,uat,prod}`)
- `docs/deployment-runbook.md` — Primary step-by-step deployment guide

## Guided Setup Workflow

When a user asks you to deploy or set up Vulcur Org from scratch, follow `docs/deployment-runbook.md` in order:

1. **Collect required inputs first:**
   - Target environment `ENV` (`dev`, `uat`, or `prod`) and `AWS_REGION` (default `us-east-1`)
   - Custom domain name (replace `gikops.site` in `deploy/frontend/overlays/${ENV}/httproute.yaml`, `deploy/frontend/overlays/${ENV}/cert.yaml`, `platform/gateway/prod/vulcur-app/gateway.yaml`, `platform/gateway/prod/idp/gateway.yaml`, and `platform/gateway/prod/idp/routes.yaml`)
   - User's VPN/office public IP (`/32`) for `clientCIDRs:` in `platform/gateway/prod/idp/routes.yaml` (required so Argo CD, Argo Rollouts, and SonarQube UIs don't return `403`)
   - Cloudflare API token (`Zone:DNS:Edit` + `Zone:Zone:Read`) passed via `TF_VAR_cloudflare_api_token` or a gitignored `secrets.auto.tfvars`
2. **Create S3 state bucket:** `vulcur-app-${ENV}-tfstate` with versioning enabled.
3. **Apply `vulcur-app` Terraform layers in order:**
   `networking` -> `iam` -> `ecr` -> `db` -> `compute` (each initialized with `-backend-config="bucket=${TF_STATE_BUCKET}"`).
4. **Connect `kubectl` & deploy `idp` Terraform:**
   Run `aws eks update-kubeconfig --region "${AWS_REGION}" --name "vulcur-${ENV}-use1-01"`, then `terraform init` and `terraform apply` in `infrastructure/terraform/idp/environments/${ENV}`.
5. **Initialize Aurora DB:**
   Run `db/aurora-init.sql` against the Aurora endpoint using credentials from AWS Secrets Manager (`vulcur/${ENV}/aurora-primary`).
6. **Build & push all 11 container images to ECR** (`--platform linux/amd64`). Note that `cartservice` builds from `src/cartservice/src`.
7. **Bootstrap GitOps & verify:**
   Apply `platform/argocd/${ENV}/root-app.yaml`, verify Argo CD applications, `vulcur-${ENV}-*` pods, `ExternalSecret`s, `Certificate`s, and the `Gateway` NLB endpoint (`kubectl get gateway -n gateway-system`) for Cloudflare **DNS only** CNAME records.
8. **Deploy CI Runners VPC, Transit Gateway & Multi-Cluster ARC (`prod-runners`):**
   Copy `infrastructure/terraform/idp/environments/prod-runners/terraform.tfvars.example` to `terraform.tfvars` (with `github_runner_token`), run `terraform init` and `terraform apply`, register `vulcur-prod-runners-01` with Prod's Argo CD (`argocd cluster add`), and set GitHub Actions secrets `SONAR_TOKEN` and `SONAR_HOST_URL` (`https://sast.vulcur.internal`).

## Conventions & Guardrails

- **Never commit secrets:** Keep `cloudflare_api_token`, `secrets.auto.tfvars`, and Aurora credentials out of Git.
- **Namespace isolation:** Each microservice deploys to its own namespace (`vulcur-${ENV}-<service>`) and communicates via Kubernetes FQDN service discovery (`<svc>.vulcur-<env>-<svc>.svc.cluster.local`).
- **Scaling:** Replicas are managed by `HorizontalPodAutoscaler`—do not set `spec.replicas` on `Deployment` manifests.
- **Validation:** Verify Kustomize changes with `kubectl kustomize deploy/<service>/overlays/<env>` before committing.
