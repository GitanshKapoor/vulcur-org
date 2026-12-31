# Vulcur Org

Production-grade cloud-native e-commerce platform architected across polyglot gRPC microservices, with end-to-end infrastructure-as-code, Kubernetes orchestration, and Gateway API traffic management.

> **Status:** Application services are in place; custom Terraform, Kubernetes manifests, and Gateway API configurations are currently under active development.

## Architecture

The platform is composed of polyglot microservices communicating over gRPC (defined in [`./protos`](./protos)):

| Service | Language | Description |
| --- | --- | --- |
| [`frontend`](./src/frontend) | Go | HTTP server serving the storefront UI and managing user sessions. |
| [`cartservice`](./src/cartservice) | C# | Manages user shopping cart state in Redis. |
| [`productcatalogservice`](./src/productcatalogservice) | Go | Serves product catalog data and search functionality. |
| [`currencyservice`](./src/currencyservice) | Node.js | Converts monetary amounts between currencies. |
| [`paymentservice`](./src/paymentservice) | Node.js | Processes mock credit card payments and returns transaction IDs. |
| [`shippingservice`](./src/shippingservice) | Go | Calculates shipping estimates and handles mock fulfillment. |
| [`emailservice`](./src/emailservice) | Python | Sends mock order confirmation emails. |
| [`checkoutservice`](./src/checkoutservice) | Go | Orchestrates cart retrieval, payment, shipping, and email notifications. |
| [`recommendationservice`](./src/recommendationservice) | Python | Generates product recommendations based on cart contents. |
| [`adservice`](./src/adservice) | Java | Serves contextual text advertisements. |
| [`loadgenerator`](./src/loadgenerator) | Python / Locust | Simulates realistic user traffic against the frontend. |
| [`shoppingassistantservice`](./src/shoppingassistantservice) | Python | AI-powered shopping assistant service. |

## Repository Structure

```text
vulcur-org/
├── src/        # Microservice source code and Dockerfiles
├── protos/     # Shared gRPC Protocol Buffer definitions
└── docs/       # Application architecture and development docs
```

Planned infrastructure directories:
- `terraform/` — Cloud infrastructure provisioning (IaC)
- `k8s/` — Kubernetes workloads, services, and Gateway API resources

## Attribution

Base application microservices and protocol buffer definitions are derived from [GoogleCloudPlatform/microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo) (see [`LICENSE.upstream`](./LICENSE.upstream)).
