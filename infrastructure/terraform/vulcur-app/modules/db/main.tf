data "aws_rds_engine_version" "aurora_postgres" {
  engine       = "aurora-postgresql"
  version      = var.engine_version != "" ? var.engine_version : null
  default_only = var.engine_version == ""
}

locals {
  cluster_identifier = "${var.project_name}-${var.environment}-aurora-${var.db_suffix}"
  db_password        = var.master_password != "" ? var.master_password : random_password.master[0].result
  engine_version     = data.aws_rds_engine_version.aurora_postgres.version
}

resource "aws_db_subnet_group" "this" {
  name       = "${local.cluster_identifier}-subnets"
  subnet_ids = var.subnet_ids

  tags = {
    Name = "${local.cluster_identifier}-subnets"
  }
}

resource "aws_security_group" "aurora" {
  name        = "${local.cluster_identifier}-sg"
  description = "Allow PostgreSQL (5432) only from VPC private subnets and optional VPN CIDRs"
  vpc_id      = var.vpc_id

  ingress {
    description = "PostgreSQL from allowed CIDRs"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    description = "Allow outbound within VPC"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.allowed_cidr_blocks
  }

  tags = {
    Name = "${local.cluster_identifier}-sg"
  }
}

resource "random_password" "master" {
  count = var.master_password == "" ? 1 : 0

  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_rds_cluster" "this" {
  cluster_identifier     = local.cluster_identifier
  engine                 = "aurora-postgresql"
  engine_version         = local.engine_version
  database_name          = var.db_name
  master_username        = var.master_username
  master_password        = local.db_password
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.aurora.id]

  storage_encrypted               = true
  backup_retention_period         = var.backup_retention_period
  deletion_protection             = var.deletion_protection
  skip_final_snapshot             = var.skip_final_snapshot
  final_snapshot_identifier       = var.skip_final_snapshot ? null : "${local.cluster_identifier}-final"
  apply_immediately               = var.apply_immediately
  enabled_cloudwatch_logs_exports = ["postgresql"]

  tags = {
    Name = local.cluster_identifier
  }
}

resource "aws_rds_cluster_instance" "this" {
  count = var.instance_count

  identifier          = "${local.cluster_identifier}-${count.index + 1}"
  cluster_identifier  = aws_rds_cluster.this.id
  instance_class      = var.instance_class
  engine              = aws_rds_cluster.this.engine
  engine_version      = aws_rds_cluster.this.engine_version
  publicly_accessible = false

  tags = {
    Name = "${local.cluster_identifier}-${count.index + 1}"
  }
}

# Store Aurora connection details in AWS Secrets Manager for ESO to sync into Kubernetes
resource "aws_secretsmanager_secret" "aurora" {
  name                    = "${var.project_name}/${var.environment}/aurora-${var.db_suffix}"
  recovery_window_in_days = var.environment == "prod" ? 30 : 0

  tags = {
    Name = "${local.cluster_identifier}-secret"
  }
}

resource "aws_secretsmanager_secret_version" "aurora" {
  secret_id = aws_secretsmanager_secret.aurora.id
  secret_string = jsonencode({
    DB_HOST     = aws_rds_cluster.this.endpoint
    DB_PORT     = "5432"
    DB_NAME     = var.db_name
    DB_USER     = var.master_username
    DB_PASSWORD = local.db_password
    DB_SSL_MODE = "require"
  })
}
