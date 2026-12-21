#!/usr/bin/env bash
# Starts policy remediation tasks for the policies in the baseline initiative
# that can fix resources themselves (Modify or DeployIfNotExists).
#
# Usage: run-remediation.sh <management-group-name> <assignment-id> <reference-id>...
# Example: run-remediation.sh platform-root \
#   /providers/Microsoft.Management/managementGroups/platform-root/providers/Microsoft.Authorization/policyAssignments/vbd-baseline \
#   inherit-tag-from-resource-group
set -euo pipefail

mg="${1:?management group name}"
assignment="${2:?policy assignment id}"
shift 2
[[ $# -gt 0 ]] || { echo "Give at least one policy reference id." >&2; exit 1; }

stamp="$(date -u +%Y%m%d%H%M)"
for ref in "$@"; do
  name="auto-${ref:0:40}-${stamp}"
  echo "Starting remediation $name"
  az policy remediation create \
    --name "$name" \
    --management-group "$mg" \
    --policy-assignment "$assignment" \
    --definition-reference-id "$ref" \
    --resource-discovery-mode ReEvaluateCompliance \
    --output none
done
