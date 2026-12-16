locals {
  make_vpc   = var.subnet_ids == null
  subnet_ids = local.make_vpc ? aws_subnet.host[*].id : var.subnet_ids
  zones      = local.make_vpc ? slice(data.aws_availability_zones.available[0].names, 0, min(2, length(data.aws_availability_zones.available[0].names))) : []
}

data "aws_availability_zones" "available" {
  count = local.make_vpc ? 1 : 0
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

data "aws_subnet" "given" {
  count = local.make_vpc ? 0 : 1
  id    = var.subnet_ids[0]
}

resource "aws_vpc" "this" {
  count = local.make_vpc ? 1 : 0

  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(local.tags, { Name = "offbox-${var.pool}" })
}

resource "aws_internet_gateway" "this" {
  count = local.make_vpc ? 1 : 0

  vpc_id = aws_vpc.this[0].id
  tags   = merge(local.tags, { Name = "offbox-${var.pool}" })
}

resource "aws_subnet" "host" {
  count = length(local.zones)

  vpc_id                  = aws_vpc.this[0].id
  availability_zone       = local.zones[count.index]
  cidr_block              = cidrsubnet(var.vpc_cidr, 4, count.index)
  map_public_ip_on_launch = true
  tags                    = merge(local.tags, { Name = "offbox-${var.pool}-${local.zones[count.index]}" })
}

resource "aws_route_table" "host" {
  count = local.make_vpc ? 1 : 0

  vpc_id = aws_vpc.this[0].id
  tags   = merge(local.tags, { Name = "offbox-${var.pool}" })

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this[0].id
  }
}

resource "aws_route_table_association" "host" {
  count = length(local.zones)

  subnet_id      = aws_subnet.host[count.index].id
  route_table_id = aws_route_table.host[0].id
}

resource "aws_security_group" "host" {
  name        = "offbox-host-${var.pool}"
  description = "Offbox host: dials out only, no inbound"
  vpc_id      = local.make_vpc ? aws_vpc.this[0].id : data.aws_subnet.given[0].vpc_id
  tags        = merge(local.tags, { Name = "offbox-host-${var.pool}" })
}

resource "aws_vpc_security_group_egress_rule" "host" {
  security_group_id = aws_security_group.host.id
  description       = "The control plane, images and packages"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
