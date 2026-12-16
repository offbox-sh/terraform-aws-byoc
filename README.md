# terraform-aws-byoc

Terraform module that runs [Offbox](https://offbox.sh) machines in your own AWS account.

It creates a **sealed pool**: EC2 hosts that run your organisation's machines as Firecracker microVMs. Offbox schedules machines onto the hosts but cannot see into them, and your IAM decides who can reach them.

## Usage

```hcl
module "offbox" {
  source = "git::https://github.com/offbox-sh/terraform-aws-byoc.git?ref=v0.1.0"

  org_id           = "org_0123456789abcdefghjkmnpqrs"
  offbox_principal = "arn:aws:iam::980575845601:role/offbox-control-plane"

  admins = ["arn:aws:iam::123456789012:role/platform-admin"]
}

output "connect_command" {
  value = module.offbox.connect_command
}
```

`offbox byoc init` writes this configuration with your organisation's values filled in. `offbox org archive show` prints them.

```sh
terraform init
terraform plan
terraform apply
$(terraform output -raw connect_command)
```

The last command records the pool at Offbox and waits for the first host. It needs no AWS credentials.

## Examples

- [basic](examples/basic): one host in a VPC the module creates
- [existing-vpc](examples/existing-vpc): hosts in your own subnets
- [sso](examples/sso): members sign in with your identity provider

## How it works

- **Hosts dial out.** The security group has no inbound rule. Offbox gets no credentials for your account.
- **Hosts join with their IAM role.** An instance proves to Offbox which role it runs as and joins the pool that names that role. No token or key is stored in the configuration, the state or user data. Who may launch an instance with the host instance profile decides who may add a host.
- **Offbox can write secrets, not read them.** Offbox assumes the writer role, with your organisation's ID as external ID, to write workspace secrets to Parameter Store. The role has no read permission.
- **The first boot verifies the release.** A host downloads the Offbox release and installs it only when its Ed25519 signature verifies against `release.ed25519.pub` in this module.
- **Access is an allow list.** `admins` and `members` are stored in Parameter Store. Machines enforce the list; Offbox cannot change it.

## Operations

### Upgrade hosts

Hosts keep the release they booted with until you upgrade them. Machines keep running during an upgrade.

```sh
offbox byoc upgrade
```

Set `auto_update = true` to let hosts follow each signed release by themselves.

### Change the number of hosts

Machines never leave their host, so the Auto Scaling group does not replace a healthy host. Instances are protected from scale-in, and a changed launch template applies only to hosts launched afterwards.

To remove a host, remove its workspaces with `offbox rm`, remove the instance's scale-in protection, then lower `hosts`. An instance that EC2 reports as failed is replaced, and the new host joins by itself.

### Remove the pool

```sh
offbox byoc disconnect
terraform destroy
```

`disconnect` refuses while workspaces remain in the pool.

## Resource names

Some names keep the prefix `hatch`, the product's former name: the IAM roles `hatch-sealed-host-<pool>`, `hatch-sealed-writer-<pool>` and `hatch-member-<pool>`, the tag `hatch:pool`, and the default Parameter Store prefix `/hatch`. Running pools depend on them.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.7 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_autoscaling_group.hosts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/autoscaling_group) | resource |
| [aws_iam_instance_profile.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_openid_connect_provider.sign_in](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider) | resource |
| [aws_iam_role.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.member](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role.writer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy.member](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy.writer](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_launch_template.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/launch_template) | resource |
| [aws_route_table.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_security_group.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_ssm_parameter.access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssm_parameter) | resource |
| [aws_subnet.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_vpc_security_group_egress_rule.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| admins | ARNs of the IAM roles, users or role sessions that administer the pool and reach every machine in it. | `list(string)` | n/a | yes |
| offbox\_principal | ARN of the IAM role Offbox's control plane runs as. It may assume the writer role and nothing else. | `string` | n/a | yes |
| org\_id | ID of your Offbox organisation (`org_…`). The writer role trusts Offbox for this organisation only. | `string` | n/a | yes |
| ami\_id | ID of the hosts' AMI. When null, the current Ubuntu 24.04 image is resolved at launch. | `string` | `null` | no |
| auto\_update | Whether hosts install each signed Offbox release by themselves. When false, a host changes only on `offbox byoc upgrade`. | `bool` | `false` | no |
| control\_url | URL of Offbox's control plane, which hosts dial out to. | `string` | `"https://app.offbox.sh"` | no |
| hosts | Number of hosts in the pool. | `number` | `1` | no |
| instance\_type | EC2 instance type of the hosts: x86\_64 with nested virtualisation or `.metal`, and local NVMe storage. | `string` | `"c8id.2xlarge"` | no |
| members | ARNs of the IAM roles, users or role sessions that may create machines in the pool and reach their own. | `list(string)` | `[]` | no |
| parameter\_prefix | Parameter Store path prefix of the pool's access list, host keys and secrets. | `string` | `"/hatch"` | no |
| permissions\_boundary | ARN of a permissions boundary to attach to the IAM roles. | `string` | `null` | no |
| pool | Name of the pool at Offbox. Part of every resource name. | `string` | `"byoc"` | no |
| root\_volume\_gb | Size of the hosts' root volume in GB. Machine disks live on the instance's local NVMe. | `number` | `30` | no |
| sign\_in | OIDC identity provider members sign in with instead of AWS identities. Set `create_provider` to false when the account already has an IAM OIDC provider for the issuer. | <pre>object({<br/>    issuer          = string<br/>    client_id       = string<br/>    create_provider = optional(bool, true)<br/>  })</pre> | `null` | no |
| subnet\_ids | IDs of existing subnets for the hosts. They need a route to the internet. When null, the module creates a VPC. | `list(string)` | `null` | no |
| tags | Tags to add to every resource. | `map(string)` | `{}` | no |
| vpc\_cidr | CIDR block of the VPC the module creates when `subnet_ids` is null. | `string` | `"10.73.0.0/16"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| account\_id | ID of the AWS account the pool is in. |
| autoscaling\_group\_name | Name of the hosts' Auto Scaling group. |
| connect\_command | Command that records the pool at Offbox and waits for its first host. Run it once after the first apply. |
| host\_role\_arn | ARN of the IAM role the hosts run as and join the pool with. |
| member\_role\_arn | ARN of the IAM role members assume through the identity provider. Null without `sign_in`. |
| pool | Name of the pool. |
| region | AWS region of the pool. |
| security\_group\_id | ID of the hosts' security group. |
| subnet\_ids | IDs of the subnets the hosts run in. |
| writer\_role\_arn | ARN of the IAM role Offbox assumes to write secrets. |
<!-- END_TF_DOCS -->

## Development

```sh
terraform fmt -check -recursive
terraform init -backend=false && terraform validate
terraform test
terraform-docs .
```

`terraform test` plans against a mocked AWS provider. It needs no credentials and creates nothing.

## License

Apache-2.0. See [LICENSE](LICENSE).
