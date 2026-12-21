# IaC scanning

Every pull request is checked before anything reaches Azure. The checks run in [`.github/workflows/iac-checks.yml`](../.github/workflows/iac-checks.yml).

| Check | Tool | Catches |
| --- | --- | --- |
| Format | `terraform fmt` | Unformatted code |
| Validate | `terraform validate` | Broken references, wrong arguments |
| Lint | TFLint with the azurerm ruleset | Invalid SKUs and values, unused declarations, missing version pins |
| Security | Checkov | Insecure settings in Terraform and in the workflows themselves |
| Policy files | `jq` | Policy definitions missing a required field |

Settings live in this folder: [`.tflint.hcl`](.tflint.hcl) and [`.checkov.yaml`](.checkov.yaml). A skipped Checkov rule needs a reason written next to it.

## Run locally

```bash
terraform fmt -check -recursive
tflint --init --config "$(pwd)/scanning/.tflint.hcl"
tflint --recursive --config "$(pwd)/scanning/.tflint.hcl"
checkov --config-file scanning/.checkov.yaml -d .
```
