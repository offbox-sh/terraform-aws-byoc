resource "aws_ssm_parameter" "access" {
  name        = "${local.directory}/access"
  description = "Offbox sealed pool ${var.pool}: who may use it"
  type        = "String"
  tags        = local.tags

  value = jsonencode({
    members = concat(var.members, local.member_arns)
    admins  = var.admins
  })
}
