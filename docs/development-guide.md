# Development Guide

Guide for building and testing **Vulcur Org** microservices locally before pushing to ECR and deploying via Argo CD.

## Prerequisites

- **Docker** (running locally)
- Language toolchains only if running outside Docker (Go, .NET, Node.js, Python, Java)

## Local Database Testing (PostgreSQL / Aurora-Compatible)

`cartservice` and `productcatalogservice` connect to PostgreSQL when `DB_HOST` is set. You can test them locally against a temporary PostgreSQL container:

```sh
docker network create vulcur-local
docker run -d --name vulcur-pg --network vulcur-local \
  -e POSTGRES_DB=vulcur -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=localpass \
  postgres:16-alpine

docker exec -i vulcur-pg psql -U postgres -d vulcur < db/aurora-init.sql
```

Build and run `productcatalogservice` or `cartservice` against `vulcur-pg` with `DB_SSL_MODE=disable`:

```sh
docker build -t vulcur-catalog:local src/productcatalogservice
docker run --rm --network vulcur-local \
  -e DB_HOST=vulcur-pg -e DB_PORT=5432 -e DB_NAME=vulcur \
  -e DB_USER=postgres -e DB_PASSWORD=localpass -e DB_SSL_MODE=disable \
  vulcur-catalog:local
```

Clean up when done:

```sh
docker rm -f vulcur-pg && docker network rm vulcur-local
```

## Updating Protocol Buffers (`protos/`)

If you edit [`protos/demo.proto`](../protos/demo.proto), regenerate the gRPC stubs in each service that uses it by running its `genproto.sh` script inside `src/<service>/`.

## Validating Kubernetes Manifests

Validate all Kustomize overlays locally before committing:

```sh
for d in deploy/*/overlays/*; do
  kubectl kustomize "$d" >/dev/null || exit 1
done
```
