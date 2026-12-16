output "connect_command" {
  description = "Command that records the pool at Offbox and waits for its first host. Run it once after the first apply."
  value       = "offbox byoc connect ${var.pool} --account ${local.account} --region ${local.region} --host-role ${aws_iam_role.host.arn} --writer-role ${aws_iam_role.writer.arn}${var.parameter_prefix == "/hatch" ? "" : " --prefix ${var.parameter_prefix}"}${local.sign_in ? " --oidc-issuer ${var.sign_in.issuer} --oidc-client-id ${var.sign_in.client_id}" : ""}"
}

output "pool" {
  description = "Name of the pool."
  value       = var.pool
}

output "account_id" {
  description = "ID of the AWS account the pool is in."
  value       = local.account
}

output "region" {
  description = "AWS region of the pool."
  value       = local.region
}

output "host_role_arn" {
  description = "ARN of the IAM role the hosts run as and join the pool with."
  value       = aws_iam_role.host.arn
}

output "writer_role_arn" {
  description = "ARN of the IAM role Offbox assumes to write secrets."
  value       = aws_iam_role.writer.arn
}

output "member_role_arn" {
  description = "ARN of the IAM role members assume through the identity provider. Null without `sign_in`."
  value       = try(aws_iam_role.member[0].arn, null)
}

output "autoscaling_group_name" {
  description = "Name of the hosts' Auto Scaling group."
  value       = aws_autoscaling_group.hosts.name
}

output "security_group_id" {
  description = "ID of the hosts' security group."
  value       = aws_security_group.host.id
}

output "subnet_ids" {
  description = "IDs of the subnets the hosts run in."
  value       = local.subnet_ids
}
