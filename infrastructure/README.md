# Infrastructure (`infrastructure/`)

Terraform infrastructure-as-code for **Vulcur Org**, separated into two ownership domains with isolated S3 state files:

1. **[`vulcur-app/`](./terraform/vulcur-app)** — Core cloud infrastructure for the application (VPC networking, IAM, Aurora PostgreSQL, EKS compute).
2. **[`idp/`](./terraform/idp)** — DevOps & Platform engineering layer (Argo CD, External Secrets Operator, Gateway API / Ingress controllers, observability).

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
    │       └── dev/
    │           ├── 01-networking/   # State key: vulcur/dev/networking.tfstate
    │           ├── 02-iam/          # State key: vulcur/dev/iam.tfstate
    │           ├── 03-db/           # State key: vulcur/dev/db.tfstate
    │           └── 04-compute/      # State key: vulcur/dev/compute.tfstate
    └── idp/                     # DevOps & Platform layer
        └── ...                  # State key: vulcur/dev/idp.tfstate
```

## Apply Order

1. `vulcur-app/environments/dev/01-networking`
2. `vulcur-app/environments/dev/02-iam`
3. `vulcur-app/environments/dev/03-db`
4. `vulcur-app/environments/dev/04-compute`
5. `idp` (reads EKS outputs from `04-compute` via `terraform_remote_state`)
