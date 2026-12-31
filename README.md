# Vulcur Org

Production-grade cloud-native e-commerce platform architected across polyglot gRPC microservices, with end-to-end AWS infrastructure-as-code, Kubernetes orchestration, GitOps delivery, and Gateway API traffic management.

> **Status:** Application services and AWS Aurora PostgreSQL support are in place; Terraform modules, platform add-ons, and Kubernetes manifests are actively being built.

## Architecture

The platform is composed of polyglot microservices communicating over gRPC (defined in [`./protos`](./protos)):

| Service | Language | Description |
| --- | --- | --- |
| [`frontend`](./src/frontend) | Go | HTTP server serving the storefront UI and managing user sessions. |
| [`cartservice`](./src/cartservice) | C# | Manages user shopping cart state (AWS Aurora PostgreSQL, Redis, or in-memory). |
| [`productcatalogservice`](./src/productcatalogservice) | Go | Serves product catalog data and search (AWS Aurora PostgreSQL or `products.json`). |
| [`currencyservice`](./src/currencyservice) | Node.js | Converts monetary amounts between currencies. |
| [`paymentservice`](./src/paymentservice) | Node.js | Processes mock credit card payments and returns transaction IDs. |
| [`shippingservice`](./src/shippingservice) | Go | Calculates shipping estimates and handles mock fulfillment. |
| [`emailservice`](./src/emailservice) | Python | Sends mock order confirmation emails. |
| [`checkoutservice`](./src/checkoutservice) | Go | Orchestrates cart retrieval, payment, shipping, and email notifications. |
| [`recommendationservice`](./src/recommendationservice) | Python | Generates product recommendations based on cart contents. |
| [`adservice`](./src/adservice) | Java | Serves contextual text advertisements. |
| [`loadgenerator`](./src/loadgenerator) | Python / Locust | Simulates realistic user traffic against the frontend. |

## Repository Structure

```text
vulcur-org/
├── src/                        # Microservice source code and Dockerfiles
├── protos/                     # Shared gRPC Protocol Buffer definitions
├── db/                         # Aurora PostgreSQL schema and seed script (aurora-init.sql)
├── infrastructure/             # Terraform IaC (see infrastructure/README.md)
│   └── terraform/
│       ├── vulcur-app/         # Core AWS infra (networking, IAM/OIDC, ECR, Aurora DB, EKS across dev/uat/prod)
│       └── idp/                # DevOps & Platform add-ons (Argo CD, Rollouts, Image Updater, ESO, Velero, cert-manager, Gateway API)
├── platform/                   # Cluster-wide GitOps CRs (ClusterIssuer, ClusterSecretStore, Gateway, Velero)
└── docs/                       # Application architecture and development docs
```

Planned:
- `deploy/` — Application Kustomize manifests (`base/` + `overlays/` + per-env `SecretStore`/`ExternalSecret` + `HTTPRoute`)

## Deployment

See the step-by-step [Deployment Runbook](./docs/deployment-runbook.md) for provisioning AWS infrastructure, initializing Aurora PostgreSQL, pushing images to ECR, and bootstrapping Argo CD.

## Attribution

Base application microservices and protocol buffer definitions are derived from [GoogleCloudPlatform/microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo).
