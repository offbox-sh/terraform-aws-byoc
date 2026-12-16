# Contributing

Issues and pull requests are welcome.

This repository is published from Offbox's main repository. A pull request merged here is applied there and released from it, so the commit that lands may differ from yours.

Before opening a pull request, run:

```sh
terraform fmt -recursive
terraform init -backend=false && terraform validate
terraform test
terraform-docs .
```

Changes to inputs, outputs or resource names need an entry in `CHANGELOG.md`. Renaming a resource or removing an input is a breaking change.
