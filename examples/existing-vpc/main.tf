terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

provider "aws" {
  region = "eu-central-1"
}

module "offbox" {
  source = "../.."

  org_id           = "org_0123456789abcdefghjkmnpqrs"
  offbox_principal = "arn:aws:iam::980575845601:role/offbox-control-plane"

  admins  = ["arn:aws:iam::123456789012:role/platform-admin"]
  members = ["arn:aws:iam::123456789012:role/developer"]

  subnet_ids    = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
  hosts         = 2
  instance_type = "c8id.4xlarge"

  permissions_boundary = "arn:aws:iam::123456789012:policy/platform-boundary"

  tags = {
    team = "platform"
  }
}

output "connect_command" {
  description = "Command that records the pool at Offbox. Run it once after the first apply."
  value       = module.offbox.connect_command
}
