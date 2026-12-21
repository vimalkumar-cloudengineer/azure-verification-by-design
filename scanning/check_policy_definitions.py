#!/usr/bin/env python3
"""Checks Azure Policy definition files before they reach Azure.

Usage: python3 check_policy_definitions.py <definitions-dir>

For each *.json file it checks:
  - the file name is kebab-case
  - displayName, description, mode, metadata.category, parameters and
    policyRule.if / policyRule.then are present
  - mode is All or Indexed, and is All when the rule targets resource groups
    (Indexed mode never evaluates resource groups)
  - the effect is a parameter with allowedValues, and its defaultValue is one
    of them; every allowed value is a real Azure Policy effect
  - every [parameters('x')] used in the rule is declared, and every declared
    parameter is used
  - Modify and DeployIfNotExists rules list roleDefinitionIds, and Modify
    rules list operations
Exits 1 with one line per problem.
"""
import json
import re
import sys
from pathlib import Path

EFFECTS = {
    "Append", "Audit", "AuditIfNotExists", "Deny", "DenyAction",
    "DeployIfNotExists", "Disabled", "Manual", "Modify",
}
PARAM_REF = re.compile(r"parameters\('([^']+)'\)")
RESOURCE_GROUP_TYPE = "Microsoft.Resources/subscriptions/resourceGroups"


def check(path: Path) -> list[str]:
    problems: list[str] = []

    def bad(msg: str) -> None:
        problems.append(f"{path.name}: {msg}")

    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*\.json", path.name):
        bad("file name must be kebab-case, for example storage-https-only.json")

    try:
        doc = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        return [f"{path.name}: not valid JSON ({e})"]

    props = doc.get("properties")
    if not isinstance(props, dict):
        return [f"{path.name}: missing properties object"]

    for key in ("displayName", "description", "mode"):
        if not isinstance(props.get(key), str) or not props[key].strip():
            bad(f"properties.{key} must be a non-empty string")
    if not isinstance(props.get("metadata", {}).get("category"), str):
        bad("properties.metadata.category is missing")

    params = props.get("parameters")
    if not isinstance(params, dict):
        bad("properties.parameters must be an object (use {} when there are none)")
        params = {}

    rule = props.get("policyRule", {})
    if "if" not in rule or "then" not in rule:
        return problems + [f"{path.name}: policyRule needs if and then"]

    rule_text = json.dumps(rule)
    mode = props.get("mode")
    if mode not in ("All", "Indexed"):
        bad(f"mode must be All or Indexed, not {mode!r}")
    if RESOURCE_GROUP_TYPE in rule_text and mode != "All":
        bad("the rule targets resource groups, so mode must be All (Indexed skips them)")

    used = set(PARAM_REF.findall(rule_text))
    for name in sorted(used - params.keys()):
        bad(f"rule uses parameter '{name}' that is not declared")
    for name in sorted(params.keys() - used):
        bad(f"parameter '{name}' is declared but never used")

    effect = rule["then"].get("effect")
    if effect != "[parameters('effect')]":
        bad("then.effect should be [parameters('effect')] so the effect can be staged and switched off")
    eff = params.get("effect")
    if isinstance(eff, dict):
        allowed = eff.get("allowedValues")
        if not isinstance(allowed, list) or not allowed:
            bad("effect parameter needs allowedValues")
            allowed = []
        for v in allowed:
            if v not in EFFECTS:
                bad(f"'{v}' is not an Azure Policy effect")
        if "Disabled" not in allowed:
            bad("effect allowedValues should include Disabled, the kill switch")
        if eff.get("defaultValue") not in allowed:
            bad("effect defaultValue must be one of its allowedValues")

        details = rule["then"].get("details", {})
        if {"Modify", "DeployIfNotExists"} & set(allowed):
            if not details.get("roleDefinitionIds"):
                bad("Modify / DeployIfNotExists rules need details.roleDefinitionIds")
        if "Modify" in allowed and not details.get("operations"):
            bad("Modify rules need details.operations")

    return problems


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    files = sorted(Path(sys.argv[1]).glob("*.json"))
    if not files:
        print(f"No policy definitions found in {sys.argv[1]}")
        return 1
    problems = [p for f in files for p in check(f)]
    for f in files:
        if not any(p.startswith(f.name + ":") for p in problems):
            print(f"ok {f.name}")
    for p in problems:
        print(f"::error::{p}" if "GITHUB_ACTIONS" in __import__("os").environ else f"ERROR {p}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
