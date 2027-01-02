<div align="center">

# Vulcur Org

**Production-grade, cloud-native e-commerce platform architected across 11 polyglot gRPC microservices on AWS EKS — provisioned with layered Terraform, GitOps-delivered via Argo CD, and secured with Envoy Gateway, cert-manager, External Secrets Operator, and Velero.**

[![AWS EKS](https://img.shields.io/badge/AWS-EKS%201.31-FF9900?style=flat-square&logo=amazonaws&logoColor=white)](./infrastructure/terraform/vulcur-app/modules/compute)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.10-7B42BC?style=flat-square&logo=terraform&logoColor=white)](./infrastructure)
[![Aurora PostgreSQL](https://img.shields.io/badge/Amazon-Aurora%20PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white)](./db/aurora-init.sql)
[![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD%20%26%20Rollouts-EF7B4D?style=flat-square&logo=argo&logoColor=white)](./platform/argocd)
[![Envoy Gateway](https://img.shields.io/badge/Gateway%20API-Envoy%20Gateway-AC6199?style=flat-square&logo=envoyproxy&logoColor=white)](./platform/gateway)
[![External Secrets](https://img.shields.io/badge/Secrets-ESO%20%2B%20Pod%20Identity-2E6CE6?style=flat-square)](./platform/eso)
[![Velero](https://img.shields.io/badge/Backups-Velero%20%2B%20S3-0091DA?style=flat-square)](./platform/velero)

[Deployment Runbook](./docs/deployment-runbook.md) · [Infrastructure Guide](./infrastructure/README.md) · [Platform GitOps](./platform/README.md) · [Development Guide](./docs/development-guide.md)

</div>

---

## Architecture

[![Vulcur Org Architecture](./docs/images/vulcur-architecture.jpg)](./docs/images/vulcur-architecture.jpg)

```mermaid
flowchart TB
    User(["User / Traffic"]) -->|HTTPS| CF["Cloudflare DNS"]
    Admin(["Admin / VPN Only"]) -->|HTTPS| CF
    CI(["GitHub Actions (OIDC)"]) -->|"Test · Trivy · Cosign"| ECR["Amazon ECR"]

    CF --> NLB_APP["App NLB + Envoy Gateway"]
    CF --> NLB_IDP["IDP NLB + Envoy Gateway"]

    subgraph RUNNERS_VPC["Runners VPC (10.30.0.0/16)"]
        subgraph RUNNERS_EKS["Runner EKS 1.31 (vulcur-prod-runners-01)"]
            ARC["GitHub ARC (vulcur-runners)<br/>+ ESO (Pod Identity)"]
        end
    end

    TGW["AWS Transit Gateway<br/>+ CloudWatch Flow Logs"]

    subgraph EKS["Prod EKS 1.31 (10.20.0.0/16 Private App Subnets)"]
        subgraph APP_NG["App Nodes (workload=app:NoSchedule)"]
            FE["frontend (Go :8080)"] -->|gRPC| SVC["11 Microservices"]
        end

        subgraph IDP_NG["IDP Nodes (workload=idp:NoSchedule)"]
            IDP["Argo CD · Rollouts · SonarQube · NFD"]
            ESO["ESO"]
            CM["cert-manager"]
            VEL["Velero"]
            ENVOY["Envoy Gateway"]
        end

        NLB_INT["Internal TLS Gateway<br/>(sast.vulcur.internal)"]
        VAP["ValidatingAdmissionPolicy (Resource Limits)"]
    end

    NLB_APP -->|"/"| FE
    NLB_IDP -.->|"VPN IP Only"| IDP
    ARC -->|"HTTPS via Route 53 PHZ"| TGW
    TGW -->|"Private :443"| NLB_INT
    NLB_INT --> IDP
    IDP -.->|"Argo CD Multi-Cluster"| TGW
    ECR -.->|"Pull"| APP_NG

    SVC -->|"TLS :5432"| DB[("Amazon Aurora<br/>(Isolated App DB Subnet)")]
    IDP -->|"TLS :5432"| IDP_DB[("Shared IDP RDS<br/>(Isolated IDP DB Subnet)")]
    ESO -->|"Pod Identity"| SM["AWS Secrets Manager"]
    ARC -->|"Pod Identity"| SM
    CM -->|"DNS-01 / Internal CA"| CF
    VEL -->|"Pod Identity"| S3["S3 Backups + EBS Snapshots"]
```

---

## Microservices

All 11 services communicate internally over gRPC (schemas in [`./protos`](./protos)) with Restricted pod security contexts (`runAsNonRoot`, `drop: ["ALL"]`, `RuntimeDefault` seccomp), zone-level `maxSkew: 1` topology spread (`topology.kubernetes.io/zone`), dedicated `workload=app` node isolation, `PodDisruptionBudget`s, and HPAs with a 300s scale-down stabilization window.

| Service | Language | Port | Storage / Dependencies | Source |
| --- | --- | --- | --- | --- |
| `frontend` | Go | `8080` (HTTP) | Downstream gRPC services | [`src/frontend`](./src/frontend) |
| `cartservice` | C# | `7070` (gRPC) | Aurora PostgreSQL (`aurora-db-credentials`) | [`src/cartservice`](./src/cartservice) |
| `productcatalogservice` | Go | `3550` (gRPC) | Aurora PostgreSQL (`aurora-db-credentials`) | [`src/productcatalogservice`](./src/productcatalogservice) |
| `checkoutservice` | Go | `5050` (gRPC) | Cart, Catalog, Payment, Shipping, Email, Currency | [`src/checkoutservice`](./src/checkoutservice) |
| `currencyservice` | Node.js | `7000` (gRPC) | Stateless | [`src/currencyservice`](./src/currencyservice) |
| `paymentservice` | Node.js | `50051` (gRPC) | Stateless (mock processor) | [`src/paymentservice`](./src/paymentservice) |
| `shippingservice` | Go | `50051` (gRPC) | Stateless | [`src/shippingservice`](./src/shippingservice) |
| `emailservice` | Python | `8080` (gRPC) | Stateless | [`src/emailservice`](./src/emailservice) |
| `recommendationservice` | Python | `8080` (gRPC) | `productcatalogservice` | [`src/recommendationservice`](./src/recommendationservice) |
| `adservice` | Java | `9555` (gRPC) | Stateless | [`src/adservice`](./src/adservice) |
| `loadgenerator` | Python / Locust | — | `frontend` | [`src/loadgenerator`](./src/loadgenerator) |

---

## Repository Structure

```text
vulcur-org/
├── .github/workflows/
│   └── image-build.yaml              # OIDC CI: SemVer tag gate, unit tests, SonarQube SAST (ARC), Trivy, Cosign, ECR push
├── src/                              # 11 polyglot microservices & Dockerfiles
├── protos/                           # Shared gRPC Protocol Buffer definitions
├── db/
│   └── aurora-init.sql               # Aurora PostgreSQL schema & idempotent catalog seed
├── infrastructure/
│   ├── README.md                     # Layered Terraform guide
│   └── terraform/
│       ├── vulcur-app/               # Core AWS infra (modules + prod stack)
│       │   ├── modules/              # networking (4-tier subnets), iam (OIDC + Pod Identity), ecr, db, compute (dual tainted NGs)
│       │   └── environments/prod/    # Isolated S3 state per layer (prod)
│       └── idp/                      # Platform operators, shared IDP RDS, gp3 StorageClass & prod-runners (VPC, TGW, Runner EKS, Route 53 PHZ)
├── platform/                         # Cluster-wide GitOps CRs (prod)
│   ├── argocd/prod/                  # App of Apps: root-app.yaml + apps/*.yaml (including multi-cluster runners)
│   ├── cert-manager/                 # Let's Encrypt ClusterIssuers (Cloudflare DNS-01) + ExternalSecret
│   ├── eso/                          # ClusterSecretStore (AWS Secrets Manager via Pod Identity)
│   ├── gateway/                      # Split Gateways: vulcur-app (public NLB), idp (VPN-locked NLB), and internal TLS (sast.vulcur.internal)
│   ├── policies/                     # Native ValidatingAdmissionPolicy enforcing pod CPU/memory requests & limits
│   ├── runners/                      # ESO ClusterSecretStore + ExternalSecret (vulcur/prod/github-runner) on Runner EKS
│   ├── sonarqube/                    # ExternalSecret (vulcur/prod/idp-db), LimitRange & ResourceQuota
│   └── velero/                       # Cluster-level & service-level backup schedules
├── deploy/                           # Per-service Kustomize manifests (<service>/base + overlays/prod)
├── docs/                             # Runbook, development guide & microservice onboarding
└── AGENTS.md                         # Guided setup instructions for AI coding agents
```

---

## Storefront & GitOps Preview

| Home Page | Checkout Screen |
| :---: | :---: |
| [![Storefront Home](./docs/img/online-boutique-frontend-1.png)](./docs/img/online-boutique-frontend-1.png) | [![Checkout Flow](./docs/img/online-boutique-frontend-2.png)](./docs/img/online-boutique-frontend-2.png) |

### Argo CD (15/15 Synced & Healthy)

[![Argo CD Prod Applications](./docs/images/argocd-prod.jpg)](./docs/images/argocd-prod.jpg)

---

## Documentation

- **[Deployment Runbook](./docs/deployment-runbook.md)** — Prerequisites, S3 state bucket setup, Terraform apply order, Aurora DB initialization, ECR image push, and Argo CD bootstrap.
- **[Development Guide](./docs/development-guide.md)** — Local Docker & PostgreSQL testing, proto regeneration, and Kustomize validation.
- **[Adding a New Microservice](./docs/adding-new-microservice.md)** — End-to-end checklist for adding a service across `src/`, `ecr`, `deploy/`, and `platform/argocd/`.
