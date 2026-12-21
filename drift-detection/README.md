# Drift detection

Code is the source of truth. A scheduled plan against live Azure shows whether anyone changed the estate outside the pipeline.

## How it works

- [`detect-drift.sh`](detect-drift.sh) runs `terraform plan -detailed-exitcode` for one stack. Exit code `0` means no drift, `2` means drift, `1` means the plan failed.
- [`drift-detection.yml`](../.github/workflows/drift-detection.yml) runs it every morning for each stack, writes the plan to the run summary and opens (or comments on) a `Drift detected` issue.
- Set `DRIFT_MODE=refresh-only` to report only changes made outside Terraform, without code changes that are waiting to be applied.
- The workflow signs in with OIDC (workload identity federation), so there is no client secret to store or rotate. Give that identity `Reader` on the estate and read access to the state container only: drift detection looks, it never changes anything.

## Setup

Repository variables used by the workflow:

| Variable | Meaning |
| --- | --- |
| `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | Federated identity the workflow signs in as |
| `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT`, `TFSTATE_CONTAINER` | Remote state location |
| `TFVARS_POLICIES`, `TFVARS_PATCHING` | Contents of each stack's tfvars file |

The workflow stays skipped until `AZURE_CLIENT_ID` is set.

## Run locally

```bash
TF_INIT_ARGS="-backend-config=storage_account_name=... -backend-config=container_name=... -backend-config=key=policies.tfstate -backend-config=resource_group_name=..." \
  ./drift-detection/detect-drift.sh policies -var-file=env.tfvars
```
