#!/usr/bin/env bash
# Self-healing step: starts a policy remediation task for every policy in the
# baseline assignment that can fix resources itself (Modify or
# DeployIfNotExists) and has non-compliant resources, then waits for each task
# and reports the result. Exits non-zero if any task fails or times out.
#
# Usage: run-remediation.sh <management-group-name> <assignment-id> [reference-id ...]
#   With no reference IDs, they are found from the current compliance data.
#
# Optional environment:
#   REMEDIATION_TIMEOUT_MINUTES  how long to wait for all tasks (default 45)
#
# Notes:
#   - Management group remediations only support the ExistingNonCompliant
#     discovery mode, so this acts on the last compliance evaluation (Azure
#     re-evaluates roughly every 24 hours, and after every change).
#   - Each task runs as the policy assignment's own managed identity.
set -euo pipefail

mg="${1:?management group name}"
assignment="${2:?policy assignment id}"
shift 2
timeout_minutes="${REMEDIATION_TIMEOUT_MINUTES:-45}"

if [[ $# -gt 0 ]]; then
  refs=("$@")
else
  assignment_lc="$(printf '%s' "$assignment" | tr '[:upper:]' '[:lower:]')"
  mapfile -t refs < <(
    az policy state list \
      --management-group "$mg" \
      --filter "policyAssignmentId eq '${assignment_lc}' and complianceState eq 'NonCompliant'" \
      --query "[?policyDefinitionAction=='modify' || policyDefinitionAction=='deployifnotexists'].policyDefinitionReferenceId" \
      --output tsv | sort -u
  )
fi

if [[ ${#refs[@]} -eq 0 ]]; then
  echo "Nothing to remediate: no non-compliant resources under self-healing policies."
  exit 0
fi

stamp="$(date -u +%Y%m%d%H%M)"
names=()
for ref in "${refs[@]}"; do
  name="auto-${ref:0:40}-${stamp}"
  echo "Starting remediation $name for $ref"
  az policy remediation create \
    --name "$name" \
    --management-group "$mg" \
    --policy-assignment "$assignment" \
    --definition-reference-id "$ref" \
    --resource-discovery-mode ExistingNonCompliant \
    --output none
  names+=("$name")
done

deadline=$(( $(date +%s) + timeout_minutes * 60 ))
failed=0
for name in "${names[@]}"; do
  while :; do
    state="$(az policy remediation show --name "$name" --management-group "$mg" --query provisioningState --output tsv)"
    case "$state" in
      Succeeded|Complete)
        counts="$(az policy remediation show --name "$name" --management-group "$mg" \
          --query "deploymentStatus.[totalDeployments, successfulDeployments, failedDeployments]" --output tsv | tr '\t' ' ')"
        read -r total ok bad <<<"$counts"
        echo "$name: $state ($ok of $total resources fixed, $bad failed)"
        if [[ "${bad:-0}" != "0" ]]; then failed=1; fi
        break
        ;;
      Failed|Canceled)
        echo "$name: $state" >&2
        failed=1
        break
        ;;
      *)
        if (( $(date +%s) > deadline )); then
          echo "$name: still $state after ${timeout_minutes} minutes" >&2
          failed=1
          break
        fi
        sleep 30
        ;;
    esac
  done
done

exit "$failed"
