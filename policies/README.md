# Policy as code

Guardrails are written as Azure Policy definitions in JSON and deployed with Terraform.

## How it works

- Each file in [`definitions/`](definitions) becomes a custom policy definition. Adding a guardrail is a pull request that adds one file.
- All definitions are grouped into one initiative, `vbd-baseline`, and assigned at a management group, so every subscription below it inherits them.
- One shared `effect` parameter moves the whole baseline from `Audit` to `Deny`. The usual rollout is audit first, fix what it finds, then deny.
- The assignment has a system-assigned identity with only the `Tag Contributor` role, so the Modify policy can fix tags and nothing else.

## Starter guardrails

| Definition | Effect | What it checks |
| --- | --- | --- |
| `require-tag-on-resource-groups` | Audit / Deny | Resource groups must carry the required tag |
| `inherit-tag-from-resource-group` | Modify | Resources copy that tag from their resource group (self-healing) |
| `allowed-locations` | Audit / Deny | Resources stay in approved regions |
| `storage-deny-public-blob-access` | Audit / Deny | No anonymous blob access |
| `storage-https-only` | Audit / Deny | HTTPS only on storage accounts |
| `keyvault-purge-protection` | Audit / Deny | Purge protection on key vaults |

## Deploy

```bash
cp example.tfvars env.tfvars   # set your own values
terraform init -backend-config=...   # see ../drift-detection/README.md
terraform plan  -var-file=env.tfvars
terraform apply -var-file=env.tfvars
```
