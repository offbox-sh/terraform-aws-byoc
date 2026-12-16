mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:sts::123456789012:assumed-role/Admin/alice"
    }
  }
  mock_data "aws_region" {
    defaults = { region = "eu-central-1" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-central-1a", "eu-central-1b", "eu-central-1c"] }
  }
  mock_data "aws_subnet" {
    defaults = { vpc_id = "vpc-0123456789abcdef0" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/mocked" }
  }
  mock_resource "aws_iam_instance_profile" {
    defaults = { arn = "arn:aws:iam::123456789012:instance-profile/mocked" }
  }
}

variables {
  org_id           = "org_2x8k"
  offbox_principal = "arn:aws:iam::980575845601:role/offbox-control-plane"
  admins           = ["arn:aws:iam::123456789012:role/platform"]
}

run "defaults" {
  command = plan

  assert {
    condition     = length(aws_vpc.this) == 1 && length(aws_subnet.host) == 2
    error_message = "Without subnet_ids the module makes its own VPC with two subnets."
  }
  assert {
    condition     = aws_launch_template.host.metadata_options[0].http_tokens == "required" && aws_launch_template.host.metadata_options[0].http_put_response_hop_limit == 1
    error_message = "A machine must never reach the host's instance metadata."
  }
  assert {
    condition     = aws_launch_template.host.cpu_options[0].nested_virtualization == "enabled"
    error_message = "A host needs nested virtualisation."
  }
  assert {
    condition     = jsondecode(aws_ssm_parameter.access.value).admins == ["arn:aws:iam::123456789012:role/platform"] && jsondecode(aws_ssm_parameter.access.value).members == []
    error_message = "The access list holds the admins, and an empty members list."
  }
  assert {
    condition     = length(aws_iam_role.member) == 0 && length(aws_iam_openid_connect_provider.sign_in) == 0
    error_message = "Without sign_in there is no member role or OIDC provider."
  }
  assert {
    condition     = jsondecode(aws_iam_role.writer.assume_role_policy).Statement[0].Condition.StringEquals["sts:ExternalId"] == "org_2x8k"
    error_message = "The writer role trusts Offbox for this organisation only."
  }
  assert {
    condition     = !strcontains(jsonencode(jsondecode(aws_iam_role_policy.writer.policy).Statement[0].Action), "Get")
    error_message = "The writer role must not read secrets."
  }
  assert {
    condition     = aws_autoscaling_group.hosts.protect_from_scale_in && aws_autoscaling_group.hosts.min_size == 1
    error_message = "One host, never scaled in by itself."
  }
}

run "the_boot_script_holds_no_secret_and_pins_the_release_key" {
  command = plan

  assert {
    condition     = strcontains(base64decode(aws_launch_template.host.user_data), "BEGIN PUBLIC KEY") && strcontains(base64decode(aws_launch_template.host.user_data), "--join-aws --control-url https://app.offbox.sh")
    error_message = "The host verifies the release with the module's key and joins as its role."
  }
  assert {
    condition     = !strcontains(base64decode(aws_launch_template.host.user_data), "TOKEN") && !strcontains(base64decode(aws_launch_template.host.user_data), "OFFBOX_HOST_SELF_UPDATES")
    error_message = "No join token in user data, and no auto-update unless asked."
  }
}

run "own_subnets_and_auto_update" {
  command = plan

  variables {
    subnet_ids  = ["subnet-0123456789abcdef0"]
    auto_update = true
    hosts       = 2
  }

  assert {
    condition     = length(aws_vpc.this) == 0 && aws_security_group.host.vpc_id == "vpc-0123456789abcdef0"
    error_message = "With subnet_ids the module makes no VPC and puts the security group in theirs."
  }
  assert {
    condition     = strcontains(base64decode(aws_launch_template.host.user_data), "OFFBOX_HOST_SELF_UPDATES=1")
    error_message = "auto_update turns on following the signed release."
  }
  assert {
    condition     = aws_autoscaling_group.hosts.desired_capacity == 2
    error_message = "hosts sets the group's size."
  }
}

run "sign_in_with_the_company_idp" {
  command = plan

  variables {
    sign_in = { issuer = "https://acme.okta.com/", client_id = "0oa1b2c3" }
  }

  assert {
    condition     = aws_iam_role.member[0].name == "hatch-member-byoc"
    error_message = "The local client derives the member role's name from the pool's."
  }
  assert {
    condition     = jsondecode(aws_iam_role.member[0].assume_role_policy).Statement[0].Condition.StringEquals["sts:RoleSessionName"] == "$${acme.okta.com:sub}"
    error_message = "A member takes the role only as their own subject."
  }
  assert {
    condition     = aws_iam_openid_connect_provider.sign_in[0].url == "https://acme.okta.com"
    error_message = "The OIDC provider is the issuer without a trailing slash."
  }
  assert {
    condition     = length(jsondecode(aws_ssm_parameter.access.value).members) == 1
    error_message = "The member role is on the access list."
  }
}

run "refuses_a_whole_account_as_offbox" {
  command = plan

  variables {
    offbox_principal = "arn:aws:iam::980575845601:root"
  }

  expect_failures = [var.offbox_principal]
}

run "refuses_an_empty_access_list" {
  command = plan

  variables {
    admins = []
  }

  expect_failures = [var.admins]
}

run "refuses_a_prefix_that_would_widen_the_policies" {
  command = plan

  variables {
    parameter_prefix = "/hatch/*"
  }

  expect_failures = [var.parameter_prefix]
}
