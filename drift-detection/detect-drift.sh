#!/usr/bin/env bash
# Runs a plan against live Azure and reports whether the estate still matches
# the code. Exit codes: 0 = no drift, 2 = drift found, 1 = error.
#
# Usage: detect-drift.sh <stack-dir> [extra terraform plan arguments]
#
# Optional environment:
#   TF_INIT_ARGS        extra arguments for terraform init, for example -backend-config values
#   DRIFT_MODE          full (default): code changes not yet applied plus changes made outside Terraform
#                       refresh-only: only changes made outside Terraform
#   DRIFT_SHOW_DETAILS  true prints the full plan. Leave it off in public CI logs: plans
#                       contain resource IDs and settings.
#   DRIFT_REPORT        file to write a short markdown report to (addresses and actions only)
set -uo pipefail

stack="${1:?usage: detect-drift.sh <stack-dir> [plan args]}"
shift

mode="${DRIFT_MODE:-full}"
case "$mode" in
  full) mode_args=() ;;
  refresh-only) mode_args=("-refresh-only") ;;
  *)
    echo "DRIFT_MODE must be full or refresh-only, not '$mode'." >&2
    exit 1
    ;;
esac

command -v jq >/dev/null || { echo "jq is required." >&2; exit 1; }

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"; rm -f "$stack/drift.tfplan"' EXIT

# shellcheck disable=SC2086
if ! terraform -chdir="$stack" init -input=false -no-color ${TF_INIT_ARGS:-} >"$workdir/init.log" 2>&1; then
  echo "terraform init failed for $stack. Run it locally with DRIFT_SHOW_DETAILS=true to see why." >&2
  if [[ "${DRIFT_SHOW_DETAILS:-false}" == "true" ]]; then cat "$workdir/init.log" >&2; fi
  exit 1
fi

# The plan goes to a file, not the log. "${arr[@]+...}" keeps an empty array
# safe under set -u on older bash (3.2 on macOS).
terraform -chdir="$stack" plan -input=false -no-color -lock=false \
  -detailed-exitcode ${mode_args[@]+"${mode_args[@]}"} -out=drift.tfplan "$@" \
  >"$workdir/plan.log" 2>&1
rc=$?

if [[ "${DRIFT_SHOW_DETAILS:-false}" == "true" ]]; then
  cat "$workdir/plan.log"
fi

report="${DRIFT_REPORT:-/dev/null}"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"

case "$rc" in
  0)
    echo "No drift in $stack."
    echo "### $stack: no drift" >>"$summary"
    exit 0
    ;;
  2)
    terraform -chdir="$stack" show -json drift.tfplan >"$workdir/plan.json"
    {
      echo "### $stack: drift found"
      echo
      echo "Changed outside Terraform:"
      jq -r '[.resource_drift[]? | "- `\(.address)` (\(.change.actions | join(", ")))"] | if length == 0 then ["- none"] else . end | .[]' "$workdir/plan.json"
      echo
      echo "Plan would change:"
      jq -r '[.resource_changes[]? | select(.change.actions != ["no-op"] and .change.actions != ["read"]) | "- `\(.address)` (\(.change.actions | join(", ")))"] | if length == 0 then ["- none"] else . end | .[]' "$workdir/plan.json"
      echo
      echo "Only Terraform addresses are shown here. Run detect-drift.sh locally with DRIFT_SHOW_DETAILS=true for the full plan."
    } | tee -a "$summary" >"$report"
    echo "Drift found in $stack."
    exit 2
    ;;
  *)
    echo "terraform plan failed for $stack. Run it locally with DRIFT_SHOW_DETAILS=true to see why." >&2
    exit 1
    ;;
esac
