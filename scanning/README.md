# IaC scanning

Every pull request and every push to `main` is checked. The checks run in [`.github/workflows/iac-checks.yml`](../.github/workflows/iac-checks.yml).

| Check | Tool | Catches |
| --- | --- | --- |
| Format | `terraform fmt` | Unformatted code |
| Validate | `terraform validate` | Broken references, wrong arguments, failed variable rules |
| Lint | TFLint with the azurerm ruleset | Invalid values, unused declarations, missing version pins |
| Security | Checkov | Insecure settings in Terraform and in the workflows themselves |
| Policy files | [`check_policy_definitions.py`](check_policy_definitions.py) | Missing fields, wrong mode (for example Indexed on a resource group rule), effects that are not real or have no `Disabled`, parameters declared but unused or used but undeclared, Modify rules without a role or operations |
| Secrets | Gitleaks | Keys, tokens and passwords anywhere in the git history |

Tool versions are pinned in the workflow, actions are pinned to commit SHAs, and provider versions are pinned by the committed `.terraform.lock.hcl` files. Settings live in this folder: [`.tflint.hcl`](.tflint.hcl) and [`.checkov.yaml`](.checkov.yaml). A skipped Checkov rule needs a reason written next to it.

These checks only block a merge when `main` has branch protection with them marked as required.

## Run locally

```bash
terraform fmt -check -recursive
python3 scanning/check_policy_definitions.py policies/definitions
tflint --init --config "$(pwd)/scanning/.tflint.hcl"
tflint --recursive --config "$(pwd)/scanning/.tflint.hcl"
checkov --config-file scanning/.checkov.yaml -d .
gitleaks detect
```
