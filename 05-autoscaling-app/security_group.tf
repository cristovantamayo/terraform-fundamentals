# --------------- Web Security Group --------------------

resource "aws_security_group" "web" {
  name        = "Web"
  description = "Allow public inbound traffic"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, { Name = "Web Server" })
}

resource "aws_vpc_security_group_ingress_rule" "web_http" {
  security_group_id = aws_security_group.web.id
  description       = "Allow HTTP from internet"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "web_https" {
  security_group_id = aws_security_group.web.id
  description       = "Allow HTTPS from internet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "web_icmp" {
  security_group_id = aws_security_group.web.id
  description       = "Allow ICMP from internet"
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "web_to_db" {
  security_group_id            = aws_security_group.web.id
  description                  = "Allow MySQL outbound to DB security group"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.db.id
  tags                         = local.common_tags
}

# --------------- DB Security Group --------------------

resource "aws_security_group" "db" {
  name        = "DB"
  description = "Allow incoming database connections"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, { Name = "Database MySQL" })
}

resource "aws_vpc_security_group_ingress_rule" "db_mysql_from_web" {
  security_group_id            = aws_security_group.db.id
  description                  = "Allow MySQL from Web security group"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.web.id
  tags                         = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "db_ssh_from_vpc" {
  security_group_id = aws_security_group.db.id
  description       = "Allow SSH from VPC"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = aws_vpc.this.cidr_block
  tags              = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "db_icmp_from_vpc" {
  security_group_id = aws_security_group.db.id
  description       = "Allow ICMP from VPC"
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
  cidr_ipv4         = aws_vpc.this.cidr_block
  tags              = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "db_http" {
  security_group_id = aws_security_group.db.id
  description       = "Allow HTTP outbound for package updates"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "db_https" {
  security_group_id = aws_security_group.db.id
  description       = "Allow HTTPS outbound for package updates"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

# --------------- ALB Security Group --------------------

resource "aws_security_group" "alb" {
  name        = "ALB-SG"
  description = "Load Balancer SG"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, { Name = "Load Balancer" })
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTP from internet"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "alb_to_autoscaling" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Allow HTTP outbound to Auto Scaling instances"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.autoscaling.id
  tags                         = local.common_tags
}

# --------------- Auto Scaling Security Group --------------------

resource "aws_security_group" "autoscaling" {
  name        = "autoscaling"
  description = "Security group that allows ssh/http and all egress traffic"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, { Name = "Auto Scaling" })
}

resource "aws_vpc_security_group_ingress_rule" "autoscaling_ssh" {
  security_group_id = aws_security_group.autoscaling.id
  description       = "Allow SSH from configured CIDR"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.allowed_ssh_cidr
  tags              = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "autoscaling_http_from_alb" {
  security_group_id            = aws_security_group.autoscaling.id
  description                  = "Allow HTTP from ALB security group"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.alb.id
  tags                         = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "autoscaling_all_outbound" {
  security_group_id = aws_security_group.autoscaling.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  tags              = local.common_tags
}

# --------------- Jenkins Security Group --------------------

resource "aws_security_group" "jenkins" {
  name        = "Jenkins"
  description = "Allow incoming connections to Jenkins machine"
  vpc_id      = aws_vpc.this.id

  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, { Name = "Jenkins Machine" })
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_ssh_from_vpc" {
  security_group_id = aws_security_group.jenkins.id
  description       = "Allow SSH from VPC"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = aws_vpc.this.cidr_block
  tags              = local.common_tags
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_icmp_from_vpc" {
  security_group_id = aws_security_group.jenkins.id
  description       = "Allow ICMP from VPC"
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
  cidr_ipv4         = aws_vpc.this.cidr_block
  tags              = local.common_tags
}

resource "aws_vpc_security_group_egress_rule" "jenkins_ssh_to_web" {
  security_group_id            = aws_security_group.jenkins.id
  description                  = "Allow SSH outbound to Web security group"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.web.id
  tags                         = local.common_tags
}
