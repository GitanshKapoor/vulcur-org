# Route 53 Private Hosted Zone (vulcur.internal) associated with both Prod & Runners VPCs
data "aws_lb" "idp_internal" {
  name = "a3edde76f13354934bf5afe1e1fe2d76"
}

resource "aws_route53_zone" "internal" {
  name    = "vulcur.internal"
  comment = "Private DNS zone shared across Prod VPC and Runners VPC over Transit Gateway"

  vpc {
    vpc_id = aws_vpc.runners.id
  }

  vpc {
    vpc_id = var.prod_vpc_id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-internal-dns"
  }
}

resource "aws_route53_record" "sast_internal" {
  zone_id = aws_route53_zone.internal.zone_id
  name    = "sast.vulcur.internal"
  type    = "A"

  alias {
    name                   = data.aws_lb.idp_internal.dns_name
    zone_id                = data.aws_lb.idp_internal.zone_id
    evaluate_target_health = true
  }
}
