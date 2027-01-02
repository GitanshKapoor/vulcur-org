# 8. SonarQube (wired to shared IDP PostgreSQL instance in idp_db.tf)

resource "kubernetes_namespace" "sonarqube" {
  metadata {
    name = "sonarqube"
  }
}

resource "kubernetes_secret" "sonarqube_db" {
  metadata {
    name      = "sonarqube-db-credentials"
    namespace = kubernetes_namespace.sonarqube.metadata[0].name
  }

  data = {
    password = random_password.idp_db.result
    jdbc-url = "jdbc:postgresql://${aws_db_instance.idp_db.endpoint}/sonarqube"
  }
}

resource "helm_release" "sonarqube" {
  name       = "sonarqube"
  repository = "https://SonarSource.github.io/helm-chart-sonarqube"
  chart      = "sonarqube"
  version    = var.sonarqube_chart_version != "" ? var.sonarqube_chart_version : null
  namespace  = kubernetes_namespace.sonarqube.metadata[0].name
  timeout    = 600

  set {
    name  = "postgresql.enabled"
    value = "false"
  }

  set {
    name  = "jdbcOverwrite.enable"
    value = "true"
  }

  set {
    name  = "jdbcOverwrite.jdbcUrl"
    value = "jdbc:postgresql://${aws_db_instance.idp_db.endpoint}/sonarqube"
  }

  set {
    name  = "jdbcOverwrite.jdbcUsername"
    value = "idp_admin"
  }

  set {
    name  = "jdbcOverwrite.jdbcSecretName"
    value = kubernetes_secret.sonarqube_db.metadata[0].name
  }

  set {
    name  = "jdbcOverwrite.jdbcSecretPasswordKey"
    value = "password"
  }

  set {
    name  = "persistence.enabled"
    value = "true"
  }

  set {
    name  = "persistence.size"
    value = "10Gi"
  }

  set {
    name  = "resources.requests.cpu"
    value = "250m"
  }

  set {
    name  = "resources.requests.memory"
    value = "1536Mi"
  }

  set {
    name  = "resources.limits.memory"
    value = "2560Mi"
  }

  depends_on = [
    aws_db_instance.idp_db,
    kubernetes_secret.sonarqube_db,
  ]
}
