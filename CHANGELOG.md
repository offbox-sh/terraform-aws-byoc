# Changelog

All notable changes to this module are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the module follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.1] - 2026-12-16

### Fixed

- The documentation check in CI uses the terraform-docs release the README is generated with.

## [0.1.0] - 2026-12-16

### Added

- Host and writer IAM roles, the pool's access list, and an optional member role with an IAM OIDC provider.
- A VPC with two public subnets, or hosts in existing subnets.
- A launch template and Auto Scaling group for the hosts.
- A first boot that verifies the Offbox release signature before installing it.

[0.1.1]: https://github.com/offbox-sh/terraform-aws-byoc/releases/tag/v0.1.1
[0.1.0]: https://github.com/offbox-sh/terraform-aws-byoc/releases/tag/v0.1.0
