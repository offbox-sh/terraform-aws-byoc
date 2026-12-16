resource "aws_iam_role" "host" {
  name                 = "hatch-sealed-host-${var.pool}"
  description          = "Offbox sealed pool ${var.pool}: its hosts"
  max_session_duration = 3600
  permissions_boundary = var.permissions_boundary
  tags                 = local.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "host" {
  name = "hatch-sealed-host"
  role = aws_iam_role.host.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadAccessListAndHostKeys"
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = ["${local.directory_arn}/access", "${local.directory_arn}/hosts/*"]
      },
      {
        Sid      = "PublishOwnKey"
        Effect   = "Allow"
        Action   = "ssm:PutParameter"
        Resource = "${local.directory_arn}/hosts/*"
      },
      {
        Sid      = "ReadWorkspaceSecrets"
        Effect   = "Allow"
        Action   = "ssm:GetParametersByPath"
        Resource = "${local.directory_arn}/env/*"
      },
      {
        Sid    = "RunCommandFromThisAccount"
        Effect = "Allow"
        Action = [
          "ssm:UpdateInstanceInformation", "ssm:ListInstanceAssociations", "ssm:DescribeAssociation",
          "ssm:UpdateInstanceAssociationStatus", "ssm:GetDocument", "ssm:DescribeDocument",
          "ec2messages:AcknowledgeMessage", "ec2messages:DeleteMessage", "ec2messages:FailMessage",
          "ec2messages:GetEndpoint", "ec2messages:GetMessages", "ec2messages:SendReply",
        ]
        Resource = "*"
      },
    ]
  })
}

resource "aws_iam_instance_profile" "host" {
  name = aws_iam_role.host.name
  role = aws_iam_role.host.name
  tags = local.tags
}

resource "aws_iam_role" "writer" {
  name                 = "hatch-sealed-writer-${var.pool}"
  description          = "Offbox control plane: write-only secrets of sealed pool ${var.pool}, organisation ${var.org_id}"
  max_session_duration = 3600
  permissions_boundary = var.permissions_boundary
  tags                 = local.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = var.offbox_principal }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "sts:ExternalId" = var.org_id } }
    }]
  })
}

resource "aws_iam_role_policy" "writer" {
  name = "hatch-sealed-writer"
  role = aws_iam_role.writer.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ssm:PutParameter", "ssm:DeleteParameter", "ssm:DeleteParameters"]
      Resource = "${local.directory_arn}/env/*"
    }]
  })
}
