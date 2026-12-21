# Policy as code

Guardrails are written as Azure Policy definitions in JSON and deployed with Terraform.

## How it works

- Each file in [`definitions/`](definitions) becomes a custom policy definition. Adding a guardrail is a pull request that adds one file, checked by [`check_policy_definitions.py`](../scanning/check_policy_definitions.py).
- All definitions are grouped into one initiative, `vbd-baseline`, and assigned at a management group, so every subscription below it inherits them. `not_scopes` leaves out scopes such as a sandbox subscription.
- Every policy has its own effect parameter. `effect` sets the default for audit/deny policies (`Audit`), `modify_effect` the default for self-healing policies (`Modify`), and `policy_effects` overrides single policies. That is how a policy moves from `Audit` to `Deny` on its own, and how any one policy, the `Modify` one included, is switched off with `Disabled`.
- The assignment has a system-assigned identity with the `Tag Contributor` role at the management group. That lets it read every resource below the management group and change tags on any of them, and nothing else.

## Starter guardrails

| Definition | Effects | What it checks |
| --- | --- | --- |
| `require-tag-on-resource-groups` | Audit, Deny, Disabled | Resource groups carry the required tag with a non-empty value |
| `inherit-tag-from-resource-group` | Modify, Disabled | A resource without the tag gets the resource group's value. A value set on the resource is never overwritten |
| `allowed-locations` | Audit, Deny, Disabled | Resources stay in approved regions. Resources with location `global`, such as DNS zones, are not affected |
| `allowed-locations-resource-groups` | Audit, Deny, Disabled | Resource groups stay in approved regions (Indexed mode skips resource groups, so they need their own rule) |
| `storage-deny-public-blob-access` | Audit, Deny, Disabled | No anonymous blob access |
| `storage-https-only` | Audit, Deny, Disabled | HTTPS only on storage accounts |
| `keyvault-purge-protection` | Audit, Deny, Disabled | Purge protection on key vaults |
| `vm-patch-orchestration-for-schedules` | Audit, Deny, Disabled | VMs in a patch group use the patch mode a maintenance schedule needs |

## Deploy

Create the state storage once with [`bootstrap/create-state-storage.sh`](../bootstrap/create-state-storage.sh) and fill in `backend.hcl` from [`backend.hcl.example`](../backend.hcl.example). Then, from the repository root:

```bash
cp policies/example.tfvars policies/env.tfvars   # set your own values
terraform -chdir=policies init -backend-config=../backend.hcl -backend-config=key=policies.tfstate
terraform -chdir=policies plan  -var-file=env.tfvars -out=policies.tfplan
terraform -chdir=policies apply policies.tfplan
```

The roles needed to apply are in [docs/identity-setup.md](../docs/identity-setup.md).
