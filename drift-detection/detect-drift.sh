#!/usr/bin/env bash
# Runs a plan against live Azure and reports whether the estate still matches
# the code. Exit codes: 0 = no drift, 2 = drift found, 1 = error.
#
# Usage: detect-drift.sh <stack-dir> [extra terraform plan arguments]
# Optional env: TF_INIT_ARGS (for example -backend-config values)
#               DRIFT_MODE=refresh-only to report only out-of-band changes
set -uo pipefail

stack="${1:?usage: detect-drift.sh <stack-dir> [plan args]}"
shift

mode_args=()
if [[ "${DRIFT_MODE:-full}" == "refresh-only" ]]; then
  mode_args+=("-refresh-only")
fi

# shellcheck disable=SC2086
terraform -chdir="$stack" init -input=false -no-color ${TF_INIT_ARGS:-} >/dev/null || exit 1

terraform -chdir="$stack" plan -input=false -no-color -lock=false \
  -detailed-exitcode "${mode_args[@]}" -out=drift.tfplan "$@"
rc=$?

summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
case "$rc" in
  0)
    echo "No drift in $stack."
    echo "### $stack: no drift" >> "$summary"
    exit 0
    ;;
  2)
    echo "Drift found in $stack."
    {
      echo "### $stack: drift found"
      echo '```'
      terraform -chdir="$stack" show -no-color drift.tfplan | tail -n 200
      echo '```'
    } >> "$summary"
    exit 2
    ;;
  *)
    echo "terraform plan failed for $stack." >&2
    exit 1
    ;;
esac
