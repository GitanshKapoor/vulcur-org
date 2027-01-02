# Shared Isolated PostgreSQL Instance for IDP Tools (SonarQube, future internal services)
# Security: isolated DB subnets (no IGW/NAT), forced TLS (rds.force_ssl=1), KMS/AES encryption,
# IAM DB auth enabled, CloudWatch audit logs, and credentials stored in AWS Secrets Manager (synced via ESO).

resource "aws_security_group" "idp_db" {
  name        = "${var.project_name}-${var.environment}-idp-db-sg"
  description = "Allow PostgreSQL (5432) only from EKS private subnets"
  vpc_id      = var.vpc_id

  ingress {
    description = "PostgreSQL from EKS private subnets"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = var.private_subnet_cidrs
  }

  egress {
    description = "Allow outbound within VPC private subnets"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.private_subnet_cidrs
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-idp-db-sg"
  }
}

resource "aws_db_subnet_group" "idp_db" {
  name       = "${var.project_name}-${var.environment}-idp-db-subnets"
  subnet_ids = var.idp_db_subnet_ids

  tags = {
    Name = "${var.project_name}-${var.environment}-idp-db-subnets"
  }
}

resource "aws_db_parameter_group" "idp_db" {
  name   = "${var.project_name}-${var.environment}-idp-db-pg16"
  family = "postgres16"

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-idp-db-pg16"
  }
}

resource "random_password" "idp_db" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "aws_db_instance" "idp_db" {
  identifier                          = "${var.project_name}-${var.environment}-idp-db"
  engine                              = "postgres"
  engine_version                      = "16"
  instance_class                      = var.idp_db_instance_class
  allocated_storage                   = 20
  max_allocated_storage               = 50
  storage_type                        = "gp3"
  storage_encrypted                   = true
  iam_database_authentication_enabled = true
  enabled_cloudwatch_logs_exports     = ["postgresql", "upgrade"]
  db_name                             = "sonarqube"
  username                            = "idp_admin"
  password                            = random_password.idp_db.result
  db_subnet_group_name                = aws_db_subnet_group.idp_db.name
  parameter_group_name                = aws_db_parameter_group.idp_db.name
  vpc_security_group_ids              = [aws_security_group.idp_db.id]
  publicly_accessible                 = false
  backup_retention_period             = var.environment == "prod" ? 3 : 1
  skip_final_snapshot                 = true
  apply_immediately                   = true

  tags = {
    Name = "${var.project_name}-${var.environment}-idp-db"
  }
}

resource "aws_secretsmanager_secret" "idp_db" {
  name                    = "${var.project_name}/${var.environment}/idp-db"
  recovery_window_in_days = var.environment == "prod" ? 30 : 0

  tags = {
    Name = "${var.project_name}-${var.environment}-idp-db-secret"
  }
}

resource "aws_secretsmanager_secret_version" "idp_db" {
  secret_id = aws_secretsmanager_secret.idp_db.id
  secret_string = jsonencode({
    DB_HOST            = aws_db_instance.idp_db.address
    DB_PORT            = "5432"
    DB_USER            = "idp_admin"
    DB_PASSWORD        = random_password.idp_db.result
    ENDPOINT           = aws_db_instance.idp_db.endpoint
    SONARQUBE_JDBC_URL = "jdbc:postgresql://${aws_db_instance.idp_db.endpoint}/sonarqube?sslmode=require"
  })
}
