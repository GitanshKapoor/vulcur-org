# Infrastructure (`infrastructure/`)

Terraform infrastructure-as-code for **Vulcur Org**, separated into two ownership domains with isolated S3 state files:

1. **[`vulcur-app/`](./terraform/vulcur-app)** — Core cloud infrastructure for the application (VPC networking, IAM, Aurora PostgreSQL, EKS compute).
2. **[`idp/`](./terraform/idp)** — DevOps & Platform engineering layer (Argo CD, External Secrets Operator, Velero, cert-manager, Gateway API / Ingress controllers, observability).

## Directory Structure

```text
infrastructure/
├── README.md
└── terraform/
    ├── vulcur-app/              # Application cloud infrastructure
    │   ├── modules/
    │   │   ├── networking/      # VPC, subnets, IGW, NAT, route tables
    │   │   ├── iam/             # EKS cluster/node roles & Pod Identity workload roles
    │   │   ├── db/              # Aurora PostgreSQL cluster & Secrets Manager secret
    │   │   └── compute/         # EKS cluster, node groups, add-ons & Pod Identity bindings
    │   └── environments/
    │       ├── dev/             # 01-networking, 02-iam, 03-db, 04-compute
    │       ├── uat/             # 01-networking, 02-iam, 03-db, 04-compute
    │       └── prod/            # 01-networking, 02-iam, 03-db, 04-compute
    └── idp/                     # DevOps & Platform layer
        └── ...                  # State key: vulcur/<env>/idp.tfstate
```

## Apply Order

For each environment (`dev`, `uat`, `prod`):

1. `vulcur-app/environments/<env>/01-networking`
2. `vulcur-app/environments/<env>/02-iam`
3. `vulcur-app/environments/<env>/03-db`
4. `vulcur-app/environments/<env>/04-compute`
5. `idp` (reads EKS outputs from `04-compute` via `terraform_remote_state`)
