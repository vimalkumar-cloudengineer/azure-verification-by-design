# Architecture

This page separates what the repository enforces today from what it is designed to enforce once the planned parts are built. The [README status table](../README.md#status) tracks the same split.

## Change flow

```mermaid
sequenceDiagram
    autonumber
    participant A as Engineer or agent
    participant R as Git repository
    participant C as IaC checks
    participant H as Human reviewer
    participant D as Deployer
    participant Z as Azure
    A->>R: Open pull request
    R->>C: fmt, validate, TFLint, Checkov, policy file checks, secret scan
    C-->>R: Pass or fail
    H->>R: Review and approve (needs branch protection)
    R->>D: Merge to main
    D->>Z: terraform apply (run by a person today, pipeline planned)
    Z->>Z: Azure Policy evaluates every request (deny, audit, modify)
```

| Step | Today | Planned |
| --- | --- | --- |
| Checks on every pull request | Enforced by the IaC checks workflow | |
| Checks and review required before merge | Needs branch protection on `main` with the checks marked required | |
| Deploy | A person runs `terraform apply` with the roles in [identity-setup.md](identity-setup.md) | Deploy workflow with a reviewed plan and an approval gate |
| Policy at request time | Enforced by Azure once the policies stack is applied | |

## Feedback loops after deployment

```mermaid
flowchart LR
    Z[(Azure estate)]
    D[Drift detection<br/>daily plan]
    I[Drift issue<br/>addresses only]
    RM[Remediation tasks<br/>daily, waits for result]
    UM[Update Manager<br/>one window per patch group]
    Z --> D --> I
    Z --> RM --> Z
    UM --> Z
```

- **Drift detection** compares the live estate with the code and opens one issue per stack, labelled `drift`. A person decides whether to bring the code up to date or roll the change back. The workflow is off until it is configured.
- **Remediation** finds non-compliant resources under self-healing policies, starts a task for each policy and waits for the result. Fixes run as the policy assignment's own identity. The workflow is off until it is configured.
- **Patching** runs one schedule per patch group, so paired machines never reboot together. A policy flags tagged machines that are not set up to be patched by a schedule.

## Staging a guardrail

1. Add or change the definition in `policies/definitions/` and open a pull request.
2. Apply with the policy at `Audit` (the default).
3. Read the compliance report and fix what it finds.
4. Set the policy to `Deny` in `policy_effects` and apply again.

`Disabled` in `policy_effects` switches off any single policy, including the self-healing `Modify` policy.

## Identities

| Identity | Can do | Cannot do |
| --- | --- | --- |
| Deployer | Manage policy, patch schedules and state; grant only Tag Contributor | Grant any other role |
| Drift detection | Read the estate and state | Change anything |
| Remediation workflow | Start remediation tasks, read compliance | Change resources directly |
| Policy assignment identity | Read resources and change tags under the management group | Anything else |

Setup steps are in [identity-setup.md](identity-setup.md).
