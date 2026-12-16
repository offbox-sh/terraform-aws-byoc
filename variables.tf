variable "org_id" {
  description = "ID of your Offbox organisation (`org_…`). The writer role trusts Offbox for this organisation only."
  type        = string

  validation {
    condition     = can(regex("^org_[0-9a-z]{1,60}$", var.org_id))
    error_message = "org_id must look like org_0123abc."
  }
}

variable "offbox_principal" {
  description = "ARN of the IAM role Offbox's control plane runs as. It may assume the writer role and nothing else."
  type        = string

  validation {
    condition     = can(regex("^arn:aws:iam::[0-9]{12}:(role|user)/[\\w+=,.@/-]+$", var.offbox_principal))
    error_message = "offbox_principal must be the ARN of one IAM role or user, not an account root or a wildcard."
  }
}

variable "admins" {
  description = "ARNs of the IAM roles, users or role sessions that administer the pool and reach every machine in it."
  type        = list(string)

  validation {
    condition     = length(var.admins) > 0
    error_message = "admins must name at least one principal."
  }
}

variable "members" {
  description = "ARNs of the IAM roles, users or role sessions that may create machines in the pool and reach their own."
  type        = list(string)
  default     = []
}

variable "pool" {
  description = "Name of the pool at Offbox. Part of every resource name."
  type        = string
  default     = "byoc"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,39}$", var.pool))
    error_message = "pool must be at most 40 lower-case letters, digits and hyphens."
  }
}

variable "control_url" {
  description = "URL of Offbox's control plane, which hosts dial out to."
  type        = string
  default     = "https://app.offbox.sh"

  validation {
    condition     = can(regex("^https://[a-z0-9.-]+(:[0-9]+)?$", var.control_url))
    error_message = "control_url must be an https:// origin without a path."
  }
}

variable "hosts" {
  description = "Number of hosts in the pool."
  type        = number
  default     = 1

  validation {
    condition     = var.hosts >= 0 && floor(var.hosts) == var.hosts
    error_message = "hosts must be a whole number, zero or more."
  }
}

variable "instance_type" {
  description = "EC2 instance type of the hosts: x86_64 with nested virtualisation or `.metal`, and local NVMe storage."
  type        = string
  default     = "c8id.2xlarge"
}

variable "subnet_ids" {
  description = "IDs of existing subnets for the hosts. They need a route to the internet. When null, the module creates a VPC."
  type        = list(string)
  default     = null
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC the module creates when `subnet_ids` is null."
  type        = string
  default     = "10.73.0.0/16"
}

variable "ami_id" {
  description = "ID of the hosts' AMI. When null, the current Ubuntu 24.04 image is resolved at launch."
  type        = string
  default     = null
}

variable "root_volume_gb" {
  description = "Size of the hosts' root volume in GB. Machine disks live on the instance's local NVMe."
  type        = number
  default     = 30

  validation {
    condition     = var.root_volume_gb >= 20
    error_message = "root_volume_gb must be at least 20."
  }
}

variable "auto_update" {
  description = "Whether hosts install each signed Offbox release by themselves. When false, a host changes only on `offbox byoc upgrade`."
  type        = bool
  default     = false
}

variable "sign_in" {
  description = "OIDC identity provider members sign in with instead of AWS identities. Set `create_provider` to false when the account already has an IAM OIDC provider for the issuer."
  type = object({
    issuer          = string
    client_id       = string
    create_provider = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.sign_in == null || can(regex("^https://[^/]", var.sign_in.issuer))
    error_message = "sign_in.issuer must be an https:// URL."
  }
}

variable "parameter_prefix" {
  description = "Parameter Store path prefix of the pool's access list, host keys and secrets."
  type        = string
  default     = "/hatch"

  validation {
    condition     = can(regex("^(/[A-Za-z0-9_.-]+)+$", var.parameter_prefix))
    error_message = "parameter_prefix must be a Parameter Store path such as /hatch."
  }
}

variable "permissions_boundary" {
  description = "ARN of a permissions boundary to attach to the IAM roles."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to add to every resource."
  type        = map(string)
  default     = {}
}
