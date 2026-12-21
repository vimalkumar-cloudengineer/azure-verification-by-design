# Remediation and self-healing

Some guardrails do more than block: they fix. Policies with the `Modify` or `DeployIfNotExists` effect correct new resources at deploy time, and remediation tasks bring existing resources back in line.

## How it works

- [`run-remediation.sh`](run-remediation.sh) starts a remediation task for each named policy in the baseline initiative, re-evaluating compliance first.
- [`policy-remediation.yml`](../.github/workflows/policy-remediation.yml) runs it every day, so drift on self-healing policies is corrected without a ticket.
- The fixes run as the policy assignment's own identity, which only holds the role its policies need (for tags, `Tag Contributor`).

## Setup

Repository variables: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `POLICY_MANAGEMENT_GROUP` (management group name) and `POLICY_ASSIGNMENT_ID` (output `assignment_id` of the policies stack). The workflow identity needs `Resource Policy Contributor` on that management group to create remediation tasks.

## Run locally

```bash
./remediation/run-remediation.sh platform-root \
  /providers/Microsoft.Management/managementGroups/platform-root/providers/Microsoft.Authorization/policyAssignments/vbd-baseline \
  inherit-tag-from-resource-group
```
