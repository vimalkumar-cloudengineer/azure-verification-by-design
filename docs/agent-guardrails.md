# Guardrails for automated agents

Automation, including AI agents, can propose and make changes far faster than people can review them one by one. This project treats that as a design input: the platform should be safe because of how it is built, not because every action is watched.

These are the design principles the repository follows. Some are enforced by the code here today and some depend on repository settings or planned work; each one says which.

1. **Agents work through the same pipeline as people.** An agent opens a pull request and gets the same checks. Requiring review before merge needs branch protection on `main`; a deploy pipeline is planned.
2. **Policy is the hard boundary.** Once a guardrail is moved to `Deny`, it applies to every identity, so an agent cannot create what the platform forbids, even with broad RBAC. Guardrails start at `Audit` and move to `Deny` one at a time.
3. **Each identity holds one job.** Read-only for observing, remediation rights only for remediating, and nothing that can change the guardrails themselves. The roles are listed in [identity-setup.md](identity-setup.md).
4. **Changing a guardrail is a reviewed change.** Policy definitions and assignments live in this repository, behind checks. Exemptions as code are planned.
5. **Self-healing is limited to known fixes, and can be switched off.** Only `Modify` and `DeployIfNotExists` policies remediate automatically, and each can be set to `Disabled` on its own. Drift becomes an issue for a person.
6. **Every action leaves evidence.** Pull requests, workflow runs, drift issues and policy compliance records show what changed, who or what changed it, and why.
