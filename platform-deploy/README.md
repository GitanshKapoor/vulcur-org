# Platform Deploy (`platform-deploy/`)

Cluster-wide Kubernetes Custom Resources (CRs) for the Internal Developer Platform, synced via **Argo CD** and kept separate from application workloads (`deploy/`).

> **Prerequisite:** The underlying controllers and CRDs (Argo CD, ESO, cert-manager, Velero, Gateway controller) are installed first by [`infrastructure/terraform/idp/`](../infrastructure/terraform/idp/README.md).

## Structure

```text
platform-deploy/
├── README.md
├── argocd/            # Root App-of-Apps / ApplicationSets
├── cert-manager/      # Let's Encrypt ClusterIssuers (staging & prod)
├── eso/               # ClusterSecretStore (AWS Secrets Manager)
├── gateway/           # GatewayClass & shared Gateway
└── velero/            # BackupStorageLocation & Velero Backup Schedules
```
