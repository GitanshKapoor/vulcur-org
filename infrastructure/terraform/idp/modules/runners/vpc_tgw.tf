data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs          = slice(data.aws_availability_zones.available.names, 0, var.az_count)
  runner_name  = "${var.project_name}-${var.environment}-runners"
  cluster_name = "${var.project_name}-${var.environment}-runners-01"
}

# ── Dedicated Runners VPC (10.30.0.0/16) ─────────────────────────────────────
resource "aws_vpc" "runners" {
  cidr_block           = var.runner_vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${local.runner_name}-vpc"
  }
}

resource "aws_internet_gateway" "runners" {
  vpc_id = aws_vpc.runners.id

  tags = {
    Name = "${local.runner_name}-igw"
  }
}

resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id                  = aws_vpc.runners.id
  cidr_block              = cidrsubnet(var.runner_vpc_cidr, 4, count.index + 2)
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                     = "${local.runner_name}-public-${local.azs[count.index]}"
    "kubernetes.io/role/elb" = "1"
  }
}

resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.runners.id
  cidr_block        = cidrsubnet(var.runner_vpc_cidr, 4, count.index)
  availability_zone = local.azs[count.index]

  tags = {
    Name                              = "${local.runner_name}-private-${local.azs[count.index]}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${local.runner_name}-nat-eip"
  }
}

resource "aws_nat_gateway" "runners" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${local.runner_name}-nat"
  }

  depends_on = [aws_internet_gateway.runners]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.runners.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.runners.id
  }

  tags = {
    Name = "${local.runner_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.runners.id

  tags = {
    Name = "${local.runner_name}-private-rt"
  }
}

resource "aws_route" "runners_default_nat" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.runners.id
}

resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# ── AWS Transit Gateway (Hub connecting Prod VPC <-> Runners VPC) ────────────
resource "aws_ec2_transit_gateway" "this" {
  description                     = "Transit Gateway connecting ${var.project_name} ${var.environment} Prod VPC and CI Runners VPC"
  default_route_table_association = "enable"
  default_route_table_propagation = "enable"
  dns_support                     = "enable"

  tags = {
    Name = "${var.project_name}-${var.environment}-tgw"
  }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "runners" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = aws_vpc.runners.id
  subnet_ids         = aws_subnet.private[*].id
  dns_support        = "enable"

  tags = {
    Name = "${local.runner_name}-tgw-attach"
  }
}

resource "aws_ec2_transit_gateway_vpc_attachment" "prod" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = var.prod_vpc_id
  subnet_ids         = var.prod_private_subnet_ids
  dns_support        = "enable"

  tags = {
    Name = "${var.project_name}-${var.environment}-prod-tgw-attach"
  }
}

# Runner VPC -> Prod VPC via Transit Gateway
resource "aws_route" "runners_to_prod" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = var.prod_vpc_cidr
  transit_gateway_id     = aws_ec2_transit_gateway.this.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.runners]
}

# Prod VPC private route tables -> Runner VPC via Transit Gateway
resource "aws_route" "prod_to_runners" {
  count = length(var.prod_private_route_table_ids)

  route_table_id         = var.prod_private_route_table_ids[count.index]
  destination_cidr_block = var.runner_vpc_cidr
  transit_gateway_id     = aws_ec2_transit_gateway.this.id

  depends_on = [aws_ec2_transit_gateway_vpc_attachment.prod]
}

# ── Transit Gateway CloudWatch Flow Logs ─────────────────────────────────────
resource "aws_cloudwatch_log_group" "tgw_flow_logs" {
  name              = "/aws/transit-gateway/${var.project_name}-${var.environment}-tgw"
  retention_in_days = 30
}

data "aws_iam_policy_document" "tgw_flow_logs_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "tgw_flow_logs" {
  name               = "${var.project_name}-${var.environment}-tgw-flow-logs-role"
  assume_role_policy = data.aws_iam_policy_document.tgw_flow_logs_assume.json
}

resource "aws_iam_role_policy" "tgw_flow_logs" {
  name = "${var.project_name}-${var.environment}-tgw-flow-logs-policy"
  role = aws_iam_role.tgw_flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "${aws_cloudwatch_log_group.tgw_flow_logs.arn}:*"
      }
    ]
  })
}

resource "aws_flow_log" "tgw" {
  transit_gateway_id       = aws_ec2_transit_gateway.this.id
  log_destination_type     = "cloud-watch-logs"
  log_destination          = aws_cloudwatch_log_group.tgw_flow_logs.arn
  iam_role_arn             = aws_iam_role.tgw_flow_logs.arn
  traffic_type             = "ALL"
  max_aggregation_interval = 60

  tags = {
    Name = "${var.project_name}-${var.environment}-tgw-flow-logs"
  }
}
