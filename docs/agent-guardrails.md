# Guardrails for automated agents

Automation, including AI agents, can propose and make changes far faster than people can review them one by one. This project treats that as a design input: the platform should be safe because of how it is built, not because every action is watched.

These are the design principles the repository follows. They describe intent; the [roadmap](../README.md#roadmap) lists what is still to build.

1. **Agents work through the same pipeline as people.** An agent opens a pull request. It gets no direct path to production and no extra rights.
2. **Policy is the hard boundary.** `Deny` policies apply to every identity, so an agent cannot create what the platform forbids, even with broad RBAC.
3. **Each identity holds one job.** Read-only for observing, remediation rights only for remediating, and nothing that can change the guardrails themselves.
4. **Changing a guardrail is a reviewed change.** Policy definitions, assignments and exemptions live in this repository, behind checks and human review.
5. **Self-healing is limited to known fixes.** Only `Modify` and `DeployIfNotExists` policies remediate automatically. Everything else becomes an issue for a person.
6. **Every action leaves evidence.** Pull requests, workflow runs, drift issues and policy compliance records show what changed, who or what changed it, and why.
