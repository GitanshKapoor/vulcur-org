# Platform (`platform/`)

Cluster-wide Kubernetes Custom Resources (CRs) for the Internal Developer Platform, organized per environment (`dev`, `uat`, `prod`) and synced via **Argo CD**.

> **Prerequisite:** The underlying controllers and CRDs (Argo CD, Argo Rollouts, ESO, cert-manager, Velero, AWS Gateway API Controller) are installed first by [`infrastructure/terraform/idp/`](../infrastructure/terraform/idp/README.md).

## Structure

```text
platform/
├── README.md
├── argocd/        # {dev,uat,prod}/applications.yaml (AppProjects + Platform Apps + ApplicationSet)
├── cert-manager/  # {dev,uat,prod}/cluster-issuer.yaml (staging for dev/uat, prod for prod)
├── eso/           # {dev,uat,prod}/cluster-secret-store.yaml
├── gateway/       # {dev,uat,prod}/gateway.yaml (+ prod/utils-routes.yaml for Argo CD & Rollouts UIs)
└── velero/        # {dev,uat,prod}/backup-schedule.yaml
```

## Bootstrap Argo CD (per environment)

```sh
kubectl apply -f platform/argocd/<env>/applications.yaml
```
