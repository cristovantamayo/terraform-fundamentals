data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "this" {
  cidr_block           = "192.168.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, { Name = "Terraform VPC" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, { Name = "Terraform IGW" })
}

resource "aws_subnet" "this" {
  for_each = {
    pub_a = {
      cidr   = "192.168.1.0/24"
      az     = data.aws_availability_zones.available.names[0]
      name   = "Public A"
      public = true
    }
    pub_b = {
      cidr   = "192.168.2.0/24"
      az     = data.aws_availability_zones.available.names[1]
      name   = "Public B"
      public = true
    }
    pvt_a = {
      cidr   = "192.168.3.0/24"
      az     = data.aws_availability_zones.available.names[0]
      name   = "Private A"
      public = false
    }
    pvt_b = {
      cidr   = "192.168.4.0/24"
      az     = data.aws_availability_zones.available.names[1]
      name   = "Private B"
      public = false
    }
  }

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = each.value.public

  tags = merge(local.common_tags, { Name = each.value.name })
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, { Name = "Terraform Public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, { Name = "Terraform Private" })
}

resource "aws_route_table_association" "this" {
  for_each = aws_subnet.this

  subnet_id      = each.value.id
  route_table_id = startswith(each.key, "pub_") ? aws_route_table.public.id : aws_route_table.private.id
}
