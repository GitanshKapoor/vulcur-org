# Adding a New Microservice

Checklist for adding a new microservice to **Vulcur Org**:

1. **Application Code (`src/<service>/`):**
   - Add your service source code and `Dockerfile`.
   - If using gRPC, add service definitions to [`protos/demo.proto`](../protos/demo.proto) and run `genproto.sh`.

2. **ECR Repository (`infrastructure/terraform/vulcur-app/modules/ecr/`):**
   - Add `<service>` to `var.services` in [`variables.tf`](../infrastructure/terraform/vulcur-app/modules/ecr/variables.tf) and apply `ecr` across `dev`, `uat`, and `prod`.

3. **Kubernetes Manifests (`deploy/<service>/`):**
   - Create `base/` (`namespace.yaml`, `deployment.yaml` with `securityContext` + `topologySpreadConstraints`, `service.yaml`, `hpa.yaml` with 300s `scaleDown` stabilization, `pdb.yaml`, `kustomization.yaml`).
   - Create `overlays/{dev,uat,prod}/` (`configmap.yaml`, `deployment-patch.yaml`, `kustomization.yaml`, plus `external-secret.yaml` if it uses Aurora).
   - Validate with `kubectl kustomize deploy/<service>/overlays/prod`.

4. **Argo CD (`platform/argocd/{dev,uat,prod}/applications.yaml`):**
   - Add `- service: <service>` to the `vulcur-microservices` `ApplicationSet` list generator.
