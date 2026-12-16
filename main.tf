data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

locals {
  account   = data.aws_caller_identity.current.account_id
  region    = data.aws_region.current.region
  partition = data.aws_partition.current.partition

  directory     = "${var.parameter_prefix}/${var.pool}"
  directory_arn = "arn:${local.partition}:ssm:${local.region}:${local.account}:parameter${local.directory}"

  # The offbox CLI finds a pool's hosts by this tag.
  tags = merge(var.tags, { "hatch:pool" = var.pool })
}
