locals {
  sign_in     = var.sign_in != null
  issuer_host = local.sign_in ? trimsuffix(trimprefix(var.sign_in.issuer, "https://"), "/") : ""
  oidc_arn    = "arn:${local.partition}:iam::${local.account}:oidc-provider/${local.issuer_host}"
  member_arns = local.sign_in ? ["arn:${local.partition}:iam::${local.account}:role/hatch-member-${var.pool}"] : []
}

resource "aws_iam_openid_connect_provider" "sign_in" {
  count = local.sign_in && try(var.sign_in.create_provider, true) ? 1 : 0

  url            = trimsuffix(var.sign_in.issuer, "/")
  client_id_list = [var.sign_in.client_id]
  tags           = local.tags
}

resource "aws_iam_role" "member" {
  count = local.sign_in ? 1 : 0

  # The offbox CLI derives this name from the pool.
  name                 = "hatch-member-${var.pool}"
  description          = "Offbox sealed pool ${var.pool}: members signed in with ${var.sign_in.issuer}"
  max_session_duration = 3600
  permissions_boundary = var.permissions_boundary
  tags                 = local.tags
  depends_on           = [aws_iam_openid_connect_provider.sign_in]

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = local.oidc_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = { StringEquals = {
        "${local.issuer_host}:aud" = var.sign_in.client_id
        "sts:RoleSessionName"      = "$${${local.issuer_host}:sub}"
      } }
    }]
  })
}

resource "aws_iam_role_policy" "member" {
  count = local.sign_in ? 1 : 0

  name = "hatch-sealed-member"
  role = aws_iam_role.member[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ssm:GetParameter"
      Resource = ["${local.directory_arn}/access", "${local.directory_arn}/hosts/*"]
    }]
  })
}
