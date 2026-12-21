# Azure verification by design

[![IaC checks](https://github.com/vimalkumar-cloudengineer/azure-verification-by-design/actions/workflows/iac-checks.yml/badge.svg)](https://github.com/vimalkumar-cloudengineer/azure-verification-by-design/actions/workflows/iac-checks.yml)

A platform engineering pattern for Azure where every change is checked before it ships, every resource is held to policy after it ships, and the estate corrects itself where it safely can.

Building a landing zone answers *"what should the estate look like?"*. This project answers the next question: *"how do we prove it still looks like that, every day, when people and automated agents are changing it faster than anyone can review by hand?"*

It is the layer that sits on top of a landing zone such as [azure-landing-zone-terraform](https://github.com/vimalkumar-cloudengineer/azure-landing-zone-terraform).

## The five pillars

| Pillar | What it does | Where |
| --- | --- | --- |
| **Policy as code** | Azure Policy definitions in JSON, grouped into an initiative and assigned at a management group with Terraform | [`policies/`](policies) |
| **IaC scanning** | Format, validate, TFLint and Checkov on every pull request | [`scanning/`](scanning), [`iac-checks.yml`](.github/workflows/iac-checks.yml) |
| **Drift detection** | A daily plan against live Azure that opens an issue when the estate no longer matches the code | [`drift-detection/`](drift-detection) |
| **Automated patching** | Azure Update Manager schedule with tag-based dynamic scope | [`patching/`](patching) |
| **Self-healing guardrails** | Modify policies plus scheduled remediation tasks that fix known issues with a narrow identity | [`remediation/`](remediation) |

## Architecture

```mermaid
flowchart TB
    subgraph Prevent["Before deploy: prevent"]
        PR[Pull request<br/>from a person or an agent]
        SCAN[IaC checks<br/>fmt · validate · TFLint · Checkov]
        REVIEW[Human review]
        PR --> SCAN --> REVIEW
    end

    subgraph Enforce["At deploy: enforce"]
        APPLY[terraform apply]
        POLICY{{Azure Policy<br/>deny · audit · modify}}
        APPLY --> POLICY
    end

    subgraph Verify["After deploy: verify and heal"]
        DRIFT[Drift detection<br/>daily plan]
        REMED[Remediation tasks<br/>daily]
        PATCH[Update Manager<br/>weekly window]
        ISSUE[Drift issue for a person]
        DRIFT --> ISSUE
    end

    REVIEW --> APPLY
    POLICY --> ESTATE[(Azure estate)]
    ESTATE --> DRIFT
    REMED --> ESTATE
    PATCH --> ESTATE
```

More detail, including the identity model, is in [docs/architecture.md](docs/architecture.md).

## Guardrails that agents work inside

Automated agents are treated like any other contributor: they open pull requests, pass the same checks, and run under identities that can do one job. `Deny` policies apply to every identity, so the boundary holds even when an agent holds broad rights. The full set of principles is in [docs/agent-guardrails.md](docs/agent-guardrails.md).

## Repository layout

```text
.
├── policies/            Policy definitions (JSON), initiative and assignment (Terraform)
│   └── definitions/     One file per guardrail
├── scanning/            TFLint and Checkov settings
├── drift-detection/     Drift detection script
├── patching/            Azure Update Manager schedule (Terraform)
├── remediation/         Remediation script for self-healing policies
├── docs/                Architecture and design principles
└── .github/workflows/   IaC checks, drift detection, remediation
```

## Getting started

1. Deploy a landing zone with a management group hierarchy.
2. Create a storage account for Terraform state and a federated identity (OIDC) for GitHub Actions.
3. Copy `example.tfvars` to `env.tfvars` in [`policies/`](policies) and [`patching/`](patching), set your values, then `terraform init`, `plan` and `apply`.
4. Set the repository variables listed in [drift-detection/README.md](drift-detection/README.md) and [remediation/README.md](remediation/README.md). The scheduled workflows stay skipped until they are set.
5. Run with `effect = "Audit"` first, fix what the compliance report shows, then switch to `Deny`.

## Status

| Built | Planned |
| --- | --- |
| Six starter policy definitions, baseline initiative and management group assignment | Policy exemptions as code, with expiry dates |
| Pull request checks: fmt, validate, TFLint, Checkov, policy file checks | Policy unit tests against sample resources |
| Drift detection script and scheduled workflow | Compliance summary posted on a schedule |
| Update Manager schedule with dynamic scope | Periodic update assessment policy, pre and post maintenance events |
| Tag remediation workflow | DeployIfNotExists policies for diagnostics and Defender for Cloud |

## Roadmap

- **Exemptions as code:** every exception reviewed in a pull request and set to expire.
- **Policy tests:** prove each guardrail allows what it should and blocks what it should before it reaches Azure.
- **More self-healing:** diagnostic settings, Defender for Cloud plans and backup through DeployIfNotExists.
- **Compliance reporting:** a regular summary of policy compliance and patch status.

## Author

Vimal Kumar K, Azure platform and cloud engineer. Portfolio: [vimalkumark.in](https://vimalkumark.in)
