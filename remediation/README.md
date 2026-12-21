# Remediation and self-healing

Some guardrails do more than block: they fix. Policies with the `Modify` or `DeployIfNotExists` effect correct new resources at deploy time, and remediation tasks bring existing resources back in line.

## How it works

- [`run-remediation.sh`](run-remediation.sh) reads the compliance data for the baseline assignment, finds every self-healing policy that has non-compliant resources, starts a remediation task for each and waits for it. It prints how many resources each task fixed and fails if a task fails or runs too long.
- [`policy-remediation.yml`](../.github/workflows/policy-remediation.yml) runs it every day in the `remediation` environment, one run at a time.
- At management group scope, remediation acts on the last compliance evaluation (Azure re-evaluates about every 24 hours and after each change).
- The fixes run as the policy assignment's own identity. The workflow identity can only start tasks and read compliance.
- To stop a policy fixing resources, set it to `Disabled` in `policy_effects` in the policies stack.

## Setup

See [docs/identity-setup.md](../docs/identity-setup.md). The workflow stays off until the repository variable `REMEDIATION_ENABLED` is `true`, and stops with a clear message if any setting is missing.

## Run locally

```bash
./remediation/run-remediation.sh platform-root \
  /providers/Microsoft.Management/managementGroups/platform-root/providers/Microsoft.Authorization/policyAssignments/vbd-baseline
```
