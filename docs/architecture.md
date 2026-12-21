# Architecture

## Change flow

Every change to the platform, whether a person or an automated agent proposes it, follows the same path.

```mermaid
sequenceDiagram
    autonumber
    participant A as Engineer or agent
    participant R as Git repository
    participant C as IaC checks
    participant H as Human reviewer
    participant P as Deploy pipeline
    participant Z as Azure
    A->>R: Open pull request
    R->>C: fmt, validate, TFLint, Checkov, policy file checks
    C-->>R: Pass or fail
    H->>R: Review and approve
    R->>P: Merge to main
    P->>Z: terraform apply
    Z->>Z: Azure Policy evaluates every request (deny, audit, modify)
```

## Feedback loops after deployment

```mermaid
flowchart LR
    Z[(Azure estate)]
    D[Drift detection<br/>daily plan]
    I[Drift issue]
    RM[Remediation tasks<br/>daily]
    UM[Update Manager<br/>weekly window]
    Z --> D --> I
    Z --> RM --> Z
    UM --> Z
```

- **Drift detection** compares the live estate with the code and opens an issue. A person decides whether to bring the code up to date or roll the change back.
- **Remediation** fixes what a policy is allowed to fix, using the policy assignment's own narrow identity.
- **Patching** keeps machines current on a schedule, with machines joining by tag.

## Identities

| Identity | Can do | Cannot do |
| --- | --- | --- |
| Deploy pipeline | Apply merged Terraform | Skip the checks or the review |
| Drift detection | Read the estate and state | Change anything |
| Remediation workflow | Start remediation tasks | Change resources directly |
| Policy assignment identity | Change tags | Anything outside its role |

All workflow identities sign in with OIDC, so there are no stored secrets.
