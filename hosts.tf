locals {
  ubuntu = "resolve:ssm:/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"

  bootstrap = templatefile("${path.module}/templates/bootstrap.sh.tftpl", {
    control_url = var.control_url
    release_key = trimspace(file("${path.module}/release.ed25519.pub"))
    pool        = var.pool
    account     = local.account
    region      = local.region
    prefix      = var.parameter_prefix
    auto_update = var.auto_update
  })
}

resource "aws_launch_template" "host" {
  name                   = "offbox-host-${var.pool}"
  description            = "Offbox sealed pool ${var.pool}: a host"
  image_id               = coalesce(var.ami_id, local.ubuntu)
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.host.id]
  user_data              = base64encode(local.bootstrap)
  update_default_version = true
  tags                   = local.tags

  iam_instance_profile {
    arn = aws_iam_instance_profile.host.arn
  }

  # Bare-metal types have KVM already and reject the option.
  dynamic "cpu_options" {
    for_each = strcontains(var.instance_type, ".metal") ? [] : [1]
    content {
      nested_virtualization = "enabled"
    }
  }

  # One hop: the host reaches IMDS, a machine on it cannot.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = var.root_volume_gb
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = merge(local.tags, { Name = "offbox-host-${var.pool}" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(local.tags, { Name = "offbox-host-${var.pool}" })
  }
}

resource "aws_autoscaling_group" "hosts" {
  name                = "offbox-hosts-${var.pool}"
  min_size            = var.hosts
  max_size            = var.hosts
  desired_capacity    = var.hosts
  vpc_zone_identifier = local.subnet_ids
  health_check_type   = "EC2"

  # Machines never leave their host, so the group must not replace one.
  protect_from_scale_in = true
  suspended_processes   = ["AZRebalance"]

  launch_template {
    id      = aws_launch_template.host.id
    version = aws_launch_template.host.latest_version
  }

  dynamic "tag" {
    for_each = local.tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = false
    }
  }

  depends_on = [aws_iam_role_policy.host, aws_ssm_parameter.access]
}
