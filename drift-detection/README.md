# Drift detection

Code is the source of truth. A scheduled plan against live Azure shows whether anyone changed the estate outside the pipeline.

## How it works

- [`detect-drift.sh`](detect-drift.sh) runs `terraform plan -detailed-exitcode` for one stack. Exit code `0` means no drift, `2` means drift, `1` means the plan failed.
- The plan is written to a file and never printed, because this repository is public and plans contain resource IDs and settings. The report lists only Terraform addresses and actions. `DRIFT_SHOW_DETAILS=true` prints the full plan when you run it yourself.
- `DRIFT_MODE=refresh-only` reports only changes made outside Terraform, without code changes waiting to be applied. Any other value is refused.
- [`drift-detection.yml`](../.github/workflows/drift-detection.yml) runs it every morning for each stack in the `drift` environment, one run at a time, and opens one issue per stack labelled `drift` (later runs comment on it).
- The workflow signs in with OIDC as a read-only identity. Tfvars come from environment secrets and are deleted at the end of the job.

## Setup

See [docs/identity-setup.md](../docs/identity-setup.md). The workflow stays off until the repository variable `DRIFT_ENABLED` is `true`, and stops with a clear message if any setting is missing.

## Run locally

```bash
TF_INIT_ARGS="-backend-config=../backend.hcl -backend-config=key=policies.tfstate" \
DRIFT_SHOW_DETAILS=true \
  ./drift-detection/detect-drift.sh policies -var-file=env.tfvars
```
