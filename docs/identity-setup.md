# Identity and access setup

Each automated job signs in as its own identity, with only the rights its one job needs. GitHub Actions signs in with OIDC (workload identity federation), so no client secret is stored anywhere.

## The identities

| Identity | Used by | Azure roles | Scope |
| --- | --- | --- | --- |
| `id-vbd-drift` | Drift detection workflow | Reader | Platform management group |
| | | Storage Blob Data Reader | Terraform state container |
| `id-vbd-remediation` | Policy remediation workflow | Resource Policy Contributor | Platform management group |
| Deployer (a person today, a pipeline later) | `terraform apply` for both stacks | Resource Policy Contributor | Platform management group |
| | | Role Based Access Control Administrator, limited by condition to assigning Tag Contributor | Platform management group |
| | | Scheduled Patching Contributor | Each subscription in the patching scope |
| | | Storage Blob Data Contributor | Terraform state container |
| Policy assignment identity (created by Terraform) | Modify policy and remediation tasks | Tag Contributor | Platform management group |

Notes on scope:

- **Tag Contributor at the management group** lets the policy assignment's identity read every resource below it and change tags on any of them. It cannot change anything else, but it is broader than "only the resources that break the tag rule".
- **Resource Policy Contributor** lets the remediation identity create remediation tasks and read compliance. The fixes themselves run as the policy assignment's identity, not as this one.
- **The role assignment condition** for the deployer stops it granting any role other than Tag Contributor. Without the condition, that role could grant Owner.
- There is no deploy workflow yet (see the roadmap), so `terraform apply` is run by a person with these roles.

## Create the GitHub identities

User-assigned managed identities avoid app registrations and secrets. Run once per identity:

```bash
az identity create --name id-vbd-drift --resource-group rg-platform-identity --location centralindia

az identity federated-credential create \
  --name github-drift \
  --identity-name id-vbd-drift \
  --resource-group rg-platform-identity \
  --issuer https://token.actions.githubusercontent.com \
  --subject "repo:<owner>/<repo>:environment:drift" \
  --audiences api://AzureADTokenExchange
```

Repeat for `id-vbd-remediation` with the subject `repo:<owner>/<repo>:environment:remediation`.

The subject ties each identity to one GitHub environment. A workflow run that is not in that environment, including one from a fork or a pull request, cannot sign in as it.

Then grant the roles in the table, for example:

```bash
mg=/providers/Microsoft.Management/managementGroups/platform-root
drift_id=$(az identity show -n id-vbd-drift -g rg-platform-identity --query principalId -o tsv)
az role assignment create --assignee-object-id "$drift_id" --assignee-principal-type ServicePrincipal --role Reader --scope "$mg"
```

## GitHub setup

1. Create two environments in the repository settings: `drift` and `remediation`. Limit each to the `main` branch, so only code that has passed review can sign in to Azure.
2. In the `drift` environment add:
   - variables `AZURE_CLIENT_ID` (client ID of `id-vbd-drift`), `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER`
   - secrets `TFVARS_POLICIES` and `TFVARS_PATCHING`, each holding that stack's tfvars file
3. In the `remediation` environment add the variables `AZURE_CLIENT_ID` (client ID of `id-vbd-remediation`), `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `POLICY_MANAGEMENT_GROUP` (management group name) and `POLICY_ASSIGNMENT_ID` (the `assignment_id` output of the policies stack).
4. Turn the workflows on with the repository variables `DRIFT_ENABLED = true` and `REMEDIATION_ENABLED = true`. Each workflow checks that all of its settings are present and stops with a clear message if one is missing.

## Public repository notes

- Workflow logs and run summaries in a public repository can be read by anyone. Drift detection therefore prints only Terraform addresses and actions, never the plan.
- GitHub turns off scheduled workflows in a public repository after 60 days with no repository activity. A commit, or re-enabling the workflow in the Actions tab, turns them back on.
