# Mule Specification Driven Development (SDD)

> **AI-assisted, spec-first development workflow for MuleSoft integration projects.**
> Define principles → Write specs → Clarify → Plan → Implement — with every step
> grounded in a living project constitution and enforced by AI agents.

---

## What is this repository?

This repository is the **specification workspace** for MuleSoft integration projects
built using the **Spec Kit** framework inside **Anypoint Code Builder (ACB)**. It
contains:

- A **project constitution** — the non-negotiable development principles that govern
  every implementation decision.
- **Feature specifications** — structured, business-facing descriptions of what each
  API or integration must do.
- **Implementation plans and tasks** — technical blueprints derived from the specs,
  ready for AI-assisted code generation.
- **Design artifacts** — RAML contracts, data models, quickstart guides.

The corresponding Mule application code lives in sibling repositories (e.g.,
`sf-crm-system-api`). This workspace drives those implementations.

---

## The SDD Workflow

```
┌─────────────────────────────────────────────────────────────┐
│                 Specification Workspace (this repo)          │
│                                                              │
│  /speckit-constitution  →  Establish governance principles   │
│         ↓                                                    │
│  /speckit-specify       →  Write feature spec (WHAT/WHY)    │
│         ↓                                                    │
│  /speckit-clarify       →  Resolve ambiguities (≤5 Qs)      │
│         ↓                                                    │
│  /speckit-plan          →  Technical design + RAML contract  │
│         ↓                                                    │
│  /speckit-tasks         →  Dependency-ordered task list      │
│         ↓                                                    │
│  /speckit-implement     →  Execute tasks via MuleSoft DX     │
└─────────────────────────────────────────────────────────────┘
```

Each command is an AI agent workflow. The AI reads the spec and constitution,
generates artifacts, and writes them to disk. You review and approve each step.

---

## Repository Structure

```
ask-spec/
  .specify/
    memory/
      constitution.md          ← Governance principles (v1.2.0)
    templates/
      constitution-template.md
      plan-template.md         ← Feature plan template
      spec-template.md         ← Feature spec template
      tasks-template.md        ← Implementation task template
    init-options.json          ← Spec Kit configuration
    feature.json               ← Active feature pointer
  specs/
    001-sf-crm-data-api/       ← Example feature
      spec.md                  ← Business specification
      plan.md                  ← Technical implementation plan
      tasks.md                 ← Implementation task list
      research.md              ← Technology decisions
      data-model.md            ← Entity mappings
      quickstart.md            ← Validation scenarios
      checklists/
        requirements.md        ← Quality checklist
      contracts/
        sf-crm-system-api-v1.raml   ← RAML 1.0 API contract
        types/                      ← RAML data types
        traits/                     ← Reusable RAML traits
  README.md                    ← This file
```

---

## Project Constitution

The project constitution (`.specify/memory/constitution.md`) defines the
non-negotiable rules for all MuleSoft projects in this workspace. It is the
source of truth for every technical decision.

**Current version**: `1.2.0` — 10 principles covering:

| # | Principle | Key rules |
|---|-----------|-----------|
| P1 | API-First Design & RAML Standards | RAML 1.0 spec before implementation; traits and types reuse |
| P2 | API-Led Connectivity | System / Process / Experience tiers; HTTP-only cross-tier |
| P3 | Code Quality & Project Structure | `implementations/` folder; `global.xml`; flow reuse; Mule 4.11.0; `certs/`; correlation ID auto-managed |
| P4 | DataWeave Standards | 5-line DWL threshold; string interpolation preferred |
| P5 | Testing (MUnit & BAT) | 80% coverage; parameterized MUnit tests; BAT every 15 min |
| P6 | Performance & Scalability | p95 SLAs; Scatter-Gather; streaming for >1K records |
| P7 | Security & Configuration | Secrets Manager; empty `apiId`; `certs/` for keystores |
| P8 | Error Handling & Observability | Global error handler; health check must verify downstream |
| P9 | Tooling & Automation | MuleSoft DX Server tools; correlation ID auto-managed by Mule |
| P10 | Documentation Standards | `docs/` with AllEvents.md, PRD.md, TDD.md, Mapping.md |

To amend the constitution:
```
/speckit-constitution  Add a new principle for <description>
```

---

## Getting Started

### Prerequisites

- **Anypoint Code Builder** (VS Code extension) with an Anypoint Platform account
- **Spec Kit** extension configured (see `.specify/init-options.json`)
- **MuleSoft DX MCP Server** connected in ACB

### Create a new feature specification

```
/speckit-specify  Create an API that exposes <description>
```

This generates `specs/NNN-<feature-name>/spec.md` — a structured, business-facing
specification focused on **what** and **why**, not implementation details.

### Clarify ambiguities

```
/speckit-clarify
```

The AI asks up to 5 targeted questions to resolve ambiguities before planning.
Answers are integrated directly into the spec.

### Generate the implementation plan

```
/speckit-plan  Use the latest connectors and Mule runtime version.
```

Produces `plan.md`, `research.md`, `data-model.md`, RAML contract (`contracts/`),
and `quickstart.md` with runnable validation scenarios.

### Generate the task list

```
/speckit-tasks
```

Produces `tasks.md` — a dependency-ordered, phase-by-phase list of implementation
tasks with file paths, parallel markers, and story labels.

### Implement

```
/speckit-implement
```

Executes the tasks using MuleSoft DX Server tools (`create_mule_project`,
`generate_mule_flow`, `implement_api_spec`, etc.). Marks tasks complete in
`tasks.md` as it progresses.

---

## Example Feature: Salesforce CRM System API

Located in `specs/001-sf-crm-data-api/`, this feature demonstrates the full
SDD workflow for a Salesforce System API that exposes Accounts, Opportunities,
and Cases with filtering, sorting, and pagination.

| Artifact | Path |
|----------|------|
| Business spec | `specs/001-sf-crm-data-api/spec.md` |
| Clarification log | `specs/001-sf-crm-data-api/spec.md#clarifications` |
| Implementation plan | `specs/001-sf-crm-data-api/plan.md` |
| RAML contract | `specs/001-sf-crm-data-api/contracts/sf-crm-system-api-v1.raml` |
| Data model | `specs/001-sf-crm-data-api/data-model.md` |
| Task list | `specs/001-sf-crm-data-api/tasks.md` |
| Quickstart guide | `specs/001-sf-crm-data-api/quickstart.md` |

The corresponding Mule application is at `../sf-crm-system-api/`.

---

## Key Design Decisions

### Spec = WHAT, Plan = HOW

Specifications describe user value in technology-agnostic language.
Implementation details (connectors, SOQL, DataWeave) belong in the plan.

### Constitution-first governance

Every spec and plan is checked against the 10-principle constitution. The AI
refuses to proceed if a principle is violated and requires documented exceptions.

### MuleSoft DX Server (P9)

Project creation, flow generation, API spec implementation, and deployment
are always delegated to the MuleSoft DX MCP Server tools. Manual file writing
of Mule XML is only permitted when the DX Server explicitly returns
`files_require_manual_update`.

### Correlation ID (P9)

Mule automatically assigns and propagates a correlation ID. No
`set-correlation-id` sub-flows, no `attributes.headers['X-Correlation-ID']`
extraction. Use `#[correlationId]` directly in loggers and response headers.

---

## Amending the Constitution

The constitution is a living document. All proposed changes go through a pull
request requiring two approvals:

```bash
git checkout -b constitution/v1.x.x-<description>
# Edit .specify/memory/constitution.md via /speckit-constitution
git commit -m "docs: amend constitution to vX.Y.Z (description)"
git push origin constitution/v1.x.x-<description>
# Open PR → Architecture lead + QA lead review
```

---

## Contributing

1. Branch from `main`: `git checkout -b feature/<NNN>-<name>`
2. Run `/speckit-specify` to create the spec
3. Run `/speckit-clarify` to resolve ambiguities
4. Run `/speckit-plan` and `/speckit-tasks`
5. Run `/speckit-implement` to generate the Mule project
6. Verify `specs/NNN-<name>/checklists/requirements.md` shows all items passing
7. Open a PR — constitution compliance checklist must be checked

---

## References

- [MuleSoft Documentation](https://docs.mulesoft.com/general/)
- [Anypoint Code Builder](https://docs.mulesoft.com/anypoint-code-builder/latest/)
- [RAML 1.0 Specification](https://github.com/raml-org/raml-spec/blob/master/versions/raml-10/raml-10.md/)
- [MUnit Parameterized Tests](https://docs.mulesoft.com/munit/latest/parameterized)
- [API-Led Connectivity](https://www.mulesoft.com/resources/api/api-led-connectivity)
- [Spec Kit Documentation](https://docs.cline.bot/)