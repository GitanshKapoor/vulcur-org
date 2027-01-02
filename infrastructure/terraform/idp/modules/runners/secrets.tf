# AWS Secrets Manager secret for GitHub Actions Runner Controller (ARC) PAT
# Synced into arc-runners/github-runner-secret on vulcur-prod-runners-01 via ESO + EKS Pod Identity.
resource "aws_secretsmanager_secret" "github_runner" {
  name                    = "${var.project_name}/${var.environment}/github-runner"
  description             = "GitHub PAT used by ARC gha-runner-scale-set on ${local.cluster_name}"
  recovery_window_in_days = 0

  tags = {
    Name = "${var.project_name}-${var.environment}-github-runner"
  }
}

resource "aws_secretsmanager_secret_version" "github_runner" {
  count = var.github_runner_token != "" ? 1 : 0

  secret_id = aws_secretsmanager_secret.github_runner.id
  secret_string = jsonencode({
    github_token = var.github_runner_token
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}
