# Azure verification by design

[![IaC checks](https://github.com/vimalkumar-cloudengineer/azure-verification-by-design/actions/workflows/iac-checks.yml/badge.svg)](https://github.com/vimalkumar-cloudengineer/azure-verification-by-design/actions/workflows/iac-checks.yml)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A platform engineering pattern for Azure where changes are checked before they merge, resources are held to policy after they ship, drift is caught every day, and the estate corrects itself where it safely can.

Building a landing zone answers *"what should the estate look like?"*. This project answers the next question: *"how do we prove it still looks like that, every day, when people and automated agents are changing it faster than anyone can review by hand?"*

It is the layer that sits on top of a landing zone such as [azure-landing-zone-terraform](https://github.com/vimalkumar-cloudengineer/azure-landing-zone-terraform).

## The five pillars

| Pillar | What it does | Where |
| --- | --- | --- |
| **Policy as code** | Azure Policy definitions in JSON, grouped into an initiative and assigned at a management group with Terraform. Each policy is staged from Audit to Deny on its own and can be switched off | [`policies/`](policies) |
| **IaC scanning** | Format, validate, TFLint, Checkov, policy file checks and a secret scan on every pull request | [`scanning/`](scanning), [`iac-checks.yml`](.github/workflows/iac-checks.yml) |
| **Drift detection** | A daily plan against live Azure that opens an issue when the estate no longer matches the code, without publishing the plan | [`drift-detection/`](drift-detection) |
| **Automated patching** | Azure Update Manager schedules per patch group, plus a policy that flags VMs a schedule cannot patch | [`patching/`](patching) |
| **Self-healing guardrails** | A Modify policy plus scheduled remediation tasks that fix known issues with a narrow identity and report the result | [`remediation/`](remediation) |

## Architecture

```mermaid
flowchart TB
    subgraph Prevent["Before deploy: prevent"]
        PR[Pull request<br/>from a person or an agent]
        SCAN[IaC checks<br/>fmt · validate · TFLint · Checkov · policy files · secrets]
        REVIEW[Human review<br/>with branch protection]
        PR --> SCAN --> REVIEW
    end

    subgraph Enforce["At deploy: enforce"]
        APPLY[terraform apply<br/>by a person today]
        POLICY{{Azure Policy<br/>deny · audit · modify}}
        APPLY --> POLICY
    end

    subgraph Verify["After deploy: verify and heal"]
        DRIFT[Drift detection<br/>daily plan]
        REMED[Remediation tasks<br/>daily]
        PATCH[Update Manager<br/>one window per patch group]
        ISSUE[Drift issue for a person]
        DRIFT --> ISSUE
    end

    REVIEW --> APPLY
    POLICY --> ESTATE[(Azure estate)]
    ESTATE --> DRIFT
    REMED --> ESTATE
    PATCH --> ESTATE
```

More detail, including what is enforced today and what is planned, is in [docs/architecture.md](docs/architecture.md). Roles and sign-in are in [docs/identity-setup.md](docs/identity-setup.md).

## Guardrails that agents work inside

Automated agents are treated like any other contributor: they open pull requests, pass the same checks, and run under identities that can do one job. Once a guardrail is at `Deny` it applies to every identity, so the boundary holds even when an agent holds broad rights. The principles, and which of them depend on repository settings or planned work, are in [docs/agent-guardrails.md](docs/agent-guardrails.md).

## Repository layout

```text
.
├── policies/            Policy definitions (JSON), initiative and assignment (Terraform)
│   └── definitions/     One file per guardrail
├── scanning/            TFLint and Checkov settings, policy file checker
├── drift-detection/     Drift detection script
├── patching/            Azure Update Manager schedules per patch group (Terraform)
├── remediation/         Remediation script for self-healing policies
├── bootstrap/           One-time Terraform state storage setup
├── docs/                Architecture, identity setup and design principles
└── .github/workflows/   IaC checks, drift detection, remediation, provider lock files
```

## Getting started

1. Deploy a landing zone with a management group hierarchy.
2. Create the Terraform state storage once with [`bootstrap/create-state-storage.sh`](bootstrap/create-state-storage.sh), then copy [`backend.hcl.example`](backend.hcl.example) to `backend.hcl` and fill it in.
3. Copy `example.tfvars` to `env.tfvars` in [`policies/`](policies) and [`patching/`](patching) and set your values.
4. Init, plan and apply each stack, with the roles listed in [docs/identity-setup.md](docs/identity-setup.md):
   ```bash
   terraform -chdir=policies init -backend-config=../backend.hcl -backend-config=key=policies.tfstate
   terraform -chdir=policies plan -var-file=env.tfvars -out=policies.tfplan
   terraform -chdir=policies apply policies.tfplan
   ```
5. Protect `main`: require a pull request review and the IaC checks to pass before merge.
6. Set up the GitHub environments and identities for drift detection and remediation, then turn them on with `DRIFT_ENABLED` and `REMEDIATION_ENABLED`.
7. Run every policy at `Audit` first, fix what the compliance report shows, then move policies to `Deny` one at a time with `policy_effects`.

## Status

| Built | Planned |
| --- | --- |
| Eight policy definitions, baseline initiative and management group assignment with per-policy effects and exclusions | Policy exemptions as code, with expiry dates |
| Pull request checks: fmt, validate, TFLint, Checkov, policy file checks, secret scan, with pinned actions and tools | Policy tests against sample resources |
| Drift detection script and scheduled workflow that keeps plans out of public logs | Deploy workflow with a reviewed plan and approval gate |
| Update Manager schedules per patch group, and a policy for the patch mode they need | Periodic update assessment policy, pre and post maintenance events |
| Remediation workflow that finds, starts and checks tasks | DeployIfNotExists policies for diagnostics and Defender for Cloud |
| State storage bootstrap and identity setup guide | Compliance summary posted on a schedule |

The scheduled workflows are off until they are configured. The code passes static checks but has not yet been tested against a live Azure estate.

## Roadmap

- **Deploy pipeline:** plan on pull request, apply on merge after approval, as its own identity.
- **Exemptions as code:** every exception reviewed in a pull request and set to expire.
- **Policy tests:** prove each guardrail allows what it should and blocks what it should before it reaches Azure.
- **More self-healing:** diagnostic settings, Defender for Cloud plans and backup through DeployIfNotExists.
- **Compliance reporting:** a regular summary of policy compliance and patch status.

## Author

Vimal Kumar K, Azure platform and cloud engineer. Portfolio: [vimalkumark.in](https://vimalkumark.in)
