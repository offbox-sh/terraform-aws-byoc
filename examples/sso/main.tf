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

  admins = ["arn:aws:iam::123456789012:role/platform-admin"]

  sign_in = {
    issuer    = "https://acme.okta.com"
    client_id = "0oa1b2c3d4e5f6g7h8i9"
  }
}

output "connect_command" {
  description = "Command that records the pool at Offbox. Run it once after the first apply."
  value       = module.offbox.connect_command
}
