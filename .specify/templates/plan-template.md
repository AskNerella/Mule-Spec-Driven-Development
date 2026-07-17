# [FEATURE_NAME] — Feature Plan

**Date**: [DATE]
**Author**: [AUTHOR]
**Status**: Draft | Under Review | Approved

---

## Summary

[One-paragraph description of the feature and its business value.]

---

## Constitution Check

Before proceeding, verify alignment with the project constitution
(`.specify/memory/constitution.md` v1.6.0):

- [ ] **P1 — API-First**: RAML spec drafted and reviewed before implementation
  begins; spec will be published to Anypoint Exchange. `GET /health` endpoint
  declared in the RAML spec with `HealthResponse` type (`status`, `error`,
  `timestamp`); endpoint is unauthenticated.
- [ ] **P2 — API-Led Connectivity**: Feature fits within the correct tier
  (System / Process / Experience); cross-tier communication via HTTP only.
- [ ] **P3 — Code Quality**: New flows follow naming conventions and the 15-processor
  limit; `global.xml` is the sole home for connector configs. If two or more
  endpoints share an identical processor sequence, `ee:dynamic-evaluate` MUST
  be used. Multiple related config values MUST be set via a single `<ee:transform>`
  producing one JSON variable (e.g., `vars.entityConfig`) — sequential
  `<set-variable>` processors for related config are **PROHIBITED**. All endpoint
  routing (including `/health`) MUST go through the APIKit Router; no additional
  HTTP Listeners beyond the APIKit Router entry point. Health check flow is in
  `implementations/` as a `<sub-flow>`, invoked via `<flow-ref>` from the
  APIKit-generated health flow — no separate HTTP listener for health.
  **ALL elements in `implementations/` MUST be `<sub-flow>`, never `<flow>`**;
  `<sub-flow>` elements MUST NOT declare `<error-handler>` (inherited from caller).
  **`<flow-ref>` usage MUST be minimized** — only use it for sub-flows called
  from two or more distinct call sites; single-use logic MUST be inlined.
- [ ] **P4 — DataWeave**: Transformations > 20 lines extracted to `.dwl` files;
  `%dw 2.0` header and explicit `output` directive present in every script.
- [ ] **P5 — Testing**: MUnit suites planned for all new flows; 80% coverage
  threshold maintained; BAT suite updated if an Experience/Process API is touched.
- [ ] **P6 — Performance**: SLA targets identified; Scatter-Gather used for
  independent calls; timeouts and streaming strategy declared where applicable.
- [ ] **P7 — Security**: No secrets in source; secure properties or Secrets Manager
  used; client-id enforcement via API Manager policy, not flow code.
- [ ] **P8 — Error Handling**: Global error handler in `global.xml`; canonical error
  schema used; correlation ID propagated; structured JSON logging enabled.
- [ ] **P9 — Tooling & Automation**: Mule project created via `create_mule_project`;
  flows generated via `generate_mule_flow`; if RAML spec was updated,
  `implement_api_spec` called to re-scaffold BEFORE manual flow edits;
  correlation ID NOT read manually (use `#[correlationId]`); no
  `set-correlation-id` sub-flow.
- [ ] **P10 — Documentation**: `docs/` folder created; `AllEvents.md` with
  MermaidJS sequence diagrams; `PRD.md`; `TDD.md`; `Mapping.xlsx` tracking
  all field mappings.

---

## API Design

**API Tier**: System API | Process API | Experience API

**RAML Spec location**: `src/main/resources/api/[api-name].raml`

**New resources / methods:**

| Resource | Method | Description | Response Codes |
|----------|--------|-------------|----------------|
| `/[resource]` | GET | [description] | 200, 400, 401, 404, 500 |

**Traits applied**: [e.g., client-id-required, pageable, correlatable]

**Breaking change?**: Yes / No — [justification if Yes, RAML major version bump required]

---

## Architecture

**Flows to create:**

| Flow Name | File | Responsibility |
|-----------|------|----------------|
| `[verb]-[resource]-flow` | `[resource]-[verb].xml` | [description] |

**Sub-flows / private flows:**

| Sub-flow Name | Responsibility |
|---------------|----------------|
| `[action]-[entity]-sub-flow` | [description] |

**Connector operations:**

| Operation | System | Config ref in global.xml |
|-----------|--------|--------------------------|
| `[system]:[actionEntity]` | [system name] | `[config-name]` |

**DataWeave transformations (external .dwl required):**

| File | Input | Output |
|------|-------|--------|
| `dwl/[map-x-to-y].dwl` | [type] | [type] |

---

## Testing Plan

**MUnit suites:**

| Suite File | Flows Covered | Happy-path? | Error-paths? |
|------------|--------------|-------------|--------------|
| `[resource]-[verb]-test.xml` | `[flow-name]` | Yes | [list error types] |

**BAT updates required**: Yes / No

**Performance targets:**

| Endpoint | p95 Target | Maximum |
|----------|-----------|---------|
| `GET /[resource]` | ≤ 500 ms | 2 000 ms |

---

## Security Considerations

- [ ] New properties added to `config-<env>.yaml` (non-secret defaults only)
- [ ] Secrets stored in Anypoint Secrets Manager / secure properties
- [ ] API Manager policy applied (client-id enforcement, rate limiting)
- [ ] TLS context verified in `global.xml`

---

## Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| [risk description] | Low/Med/High | Low/Med/High | [mitigation] |

---

## Dependencies

- [ ] RAML spec approved and published to Exchange
- [ ] Upstream System API available in target environment
- [ ] Anypoint API Manager instance created and `apiId` captured
- [ ] Infrastructure (workers, CloudHub app) provisioned

---

## Open Questions

1. [Question requiring stakeholder input]
