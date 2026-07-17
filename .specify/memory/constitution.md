<!--
SYNC IMPACT REPORT
Version change: 1.6.0 → 1.7.0 (MINOR: two new P3 rules — sub-flow mandate for implementations/ + minimize flow-ref)
Modified principles:
  - P3 Code Quality: added "Sub-flow mandate for implementations/" rule
  - P3 Code Quality: added "Minimize flow-ref" rule
Added sections: none
Removed sections: none
Templates requiring updates:
  ✅ .specify/templates/plan-template.md (P3 checklist items added)
  ✅ .specify/memory/constitution.md — this file
Follow-up TODOs:
  - sf-crm-system-api: convert <flow> to <sub-flow> in all files under implementations/
    (get-accounts.xml, get-opportunities.xml, get-cases.xml, common-flows.xml get-health-flow)
  - sf-crm-system-api: remove <error-handler> elements from sub-flows (inherited from caller)

---

PREVIOUS REPORTS ARCHIVED BELOW
Version change: 1.5.0 → 1.6.0 (MINOR: variable grouping rule + APIKit-only routing rule added to P3)
Modified principles:
  - P3 Code Quality: multiple <set-variable> processors for related config PROHIBITED;
    use a single <ee:transform> with one JSON variable instead
  - P3 Code Quality: additional HTTP Listeners beyond the APIKit Router entry point PROHIBITED;
    all endpoint routing (including /health) handled exclusively by APIKit Router
Templates requiring updates:
  ✅ .specify/templates/plan-template.md (P3 checklist items + version ref)
-->

# MuleSoft Application — Project Constitution

**Version**: 1.7.0
**Ratification Date**: 2026-07-15
**Last Amended**: 2026-07-17
**Status**: Active

---

## Purpose

This constitution establishes the non-negotiable development principles, quality
standards, and governance rules for all MuleSoft integration projects in this
repository. Every feature specification, architectural decision, and code change
MUST be evaluated against these principles before acceptance.

---

## Scope

Applies to all Mule 4 applications, RAML/OAS API specifications, DataWeave
transformations, MUnit test suites, deployment descriptors, and CI/CD pipeline
configurations produced within this project. External dependencies and
third-party connectors must comply where feasible; exceptions require documented
justification.

---

## Principles

### Principle 1 — API-First Design & RAML Specification Standards

All APIs MUST be designed as RAML 1.0 (or OAS 3.0) specifications **before**
any implementation begins. The spec is the authoritative contract; implementation
MUST conform to it, never the reverse.

**RAML Specification Rules:**

- Use **RAML 1.0** as the default specification language for all REST APIs.
- Resource names MUST use plural nouns in **kebab-case**
  (e.g., `/customer-orders`, `/payment-methods`).
- Every resource MUST declare the full set of supported HTTP methods; undeclared
  methods MUST return `405 Method Not Allowed`.
- HTTP method semantics MUST be respected:
  - `GET` — read-only, idempotent, no request body.
  - `POST` — create a new resource; returns `201 Created` with `Location` header.
  - `PUT` — full replacement, idempotent; returns `200 OK` or `204 No Content`.
  - `PATCH` — partial update, returns `200 OK`.
  - `DELETE` — idempotent removal; returns `204 No Content`.
- Every operation MUST declare all possible HTTP response codes and their
  corresponding response bodies (minimally: `200/201`, `400`, `401`, `403`,
  `404`, `422`, `500`).
- Common cross-cutting concerns (pagination, error response schema, correlation
  headers, client-id enforcement) MUST be extracted into **RAML traits** and
  reused via `is:` across resources.
- Shared data types MUST reside in a dedicated `types/` directory and be
  referenced with `!include`; inline type definitions longer than 10 lines are
  prohibited in resource method declarations.
- Request and response bodies MUST include at least one `example`.
- API versioning MUST appear in the URI as `/v{major}` (e.g., `/api/v1`).
- The `#%RAML 1.0` root block MUST include: `title`, `version`, `baseUri`,
  `description`, `mediaType`, and `securitySchemes`.
- All query parameters and headers MUST declare `type`, `required`, and
  `description`.
- RAML specs MUST be published to **Anypoint Exchange** before the implementing
  Mule application is deployed to any non-local environment.
- Breaking changes MUST increment the major version.
- **When a RAML spec is updated** (new resources, changed types, new traits,
  version bump), `implement_api_spec` MUST be called immediately to re-scaffold
  the APIkit flows before any manual implementation work for the new endpoints
  begins. Stale APIkit flows that no longer match the RAML contract are a
  code-quality violation.
- Every API RAML spec MUST declare a **`GET /health`** endpoint with the
  following response schema. The endpoint MUST NOT require authentication so
  monitoring agents can poll it without consumer credentials:

  ```yaml
  /health:
    get:
      description: Returns the operational status of this API and its downstream dependencies.
      responses:
        200:
          body:
            application/json:
              type: HealthResponse
  ```

  The `HealthResponse` type MUST include:
  - `status` — String, required. Allowed values: `"UP"` or `"DEGRADED"`.
  - `error` — String, optional. Human-readable description when `status` is
    `"DEGRADED"`. MUST be omitted or null when `status` is `"UP"`.
  - `timestamp` — DateTime (ISO 8601 UTC), required.
  - Additional dependency-specific keys (e.g., `salesforce`, `database`) SHOULD
    be included with their own `"UP"` / `"DEGRADED"` values to aid diagnosis.

**Rationale**: API-first decouples contracts from implementation, enables parallel
development, and ensures Exchange discoverability before any code is written.

---

### Principle 2 — API-Led Connectivity Architecture

All integration solutions MUST follow the **API-led connectivity** pattern,
organizing Mule applications into three distinct tiers:

| Tier | Responsibility | Project Name Suffix |
|------|---------------|---------------------|
| **System API** | Thin, direct access to a single backend system. No business logic. | `-system-api` |
| **Process API** | Orchestrates System APIs; encapsulates business logic. | `-process-api` |
| **Experience API** | Tailors aggregated data for a specific consumer channel. | `-exp-api` |

**Architecture rules:**

- Each tier MUST be a **separately deployable** Mule application with its own
  RAML spec, Exchange asset, and CI/CD pipeline.
- Cross-tier calls MUST go through the published HTTP/HTTPS endpoint.
- A Process API MUST NOT call another Process API directly.
- All inter-tier communication in staging/production MUST use HTTPS TLS 1.2+.

**Rationale**: Tier separation enables independent scaling, reuse, and prevents
tight coupling.

---

### Principle 3 — Code Quality & Project Structure Standards

**Mule Runtime version**: All projects MUST target **Mule Runtime 4.11.0** as
the minimum runtime version (`minMuleVersion` in `mule-artifact.json`).

**Required project layout:**

```
<project-name>/
  src/
    main/
      mule/
        global.xml                   # Connectors, error handler, properties, global-property
        implementations/
          <resource>-<verb>.xml      # One file per endpoint group (sub-flows only)
        <main-flow>.xml              # APIkit router entry point (flows only)
      resources/
        api/                         # RAML spec + types + examples
        certs/                       # TLS certificates and keystores
        config/
          config.yaml                # Baseline config (non-secret defaults)
          config-dev.yaml
          config-uat.yaml
          config-prod.yaml           # ${secure::...} refs only
        dwl/
          <endpoint>/                # DataWeave files grouped per endpoint
    test/
      munit/                         # MUnit test suites
        resources/                   # Mock payloads and fixture data
  docs/                              # Generated documentation (see P10)
  pom.xml
  mule-artifact.json
```

**Naming conventions:**

| Artifact | Convention | Example |
|----------|-----------|---------|
| Mule project | kebab-case | `orders-process-api` |
| Flow name | kebab-case, `<verb>-<resource>-flow` | `get-orders-flow` |
| Sub-flow name | kebab-case, descriptive verb phrase | `validate-order-payload` |
| Connector `doc:name` | `<system>:<actionEntity>` camelCase | `sf:queryAccounts` |
| DataWeave variable | camelCase | `rawOrderPayload` |
| YAML property key | dot-separated camelCase | `http.port` |

**Code quality rules:**

- Each Mule XML file in `implementations/` MUST contain flows related to a
  **single endpoint group**; no catch-all files.
- `global.xml` MUST be the single home for all connector configs, global error
  handlers, object stores, caching strategies, API Autodiscovery, and global
  property elements. The file MUST be named **`global.xml`**.
- `global.xml` MUST declare **global properties** for `mule.env` and
  `mule.encryptKey` to make these values available throughout the application
  without requiring system property injection at every reference point.
- Flows MUST NOT exceed **15 processors** (excluding error handlers). Extract
  logic into sub-flows or private flows.
- Magic values MUST be externalized to YAML config.
- All flows with an HTTP Listener MUST use **APIkit Router**; manual HTTP routing
  by `when` expression is prohibited for REST APIs.
- **A Mule application MUST NOT define more than one HTTP Listener** — the single
  listener connected to the APIKit Router main flow. All REST API endpoint routing
  — including `/health` — is handled exclusively by the APIKit Router based on the
  RAML contract. Creating additional flows with dedicated HTTP Listeners for
  individual API endpoints is **PROHIBITED**.
- `doc:name` MUST be provided on every processor; generic defaults are not
  acceptable.
- Dead flows MUST be removed before merging.
- **Before implementing a new flow**, developers MUST first check whether an
  existing flow or sub-flow in the project already serves the same purpose and
  can be reused via `<flow-ref>`. Duplicate flows that perform identical logic
  are a code-quality violation. Be consciously flow-count minimal.
- **When two or more endpoints or flows share an identical processor sequence**,
  the **`ee:dynamic-evaluate`** component MUST be used to drive the differences
  dynamically from a DataWeave expression or a variable, rather than duplicating
  the entire flow per endpoint.
- **When a flow requires multiple related configuration values**, these MUST be
  consolidated into a **single `<ee:transform>` processor** that sets **one JSON
  variable** (e.g., `vars.entityConfig`) containing all values as fields. Using
  sequential `<set-variable>` processors for related config values is
  **PROHIBITED**.
- The **health check flow** (`get-health-flow`) MUST reside in
  `src/main/mule/implementations/` as a `<sub-flow>`. The APIKit Router
  dispatches `GET /health` to its generated health flow; that flow MUST invoke
  `get-health-flow` via `<flow-ref>`.
- **Correlation ID** is automatically managed by the Mule runtime. Flows MUST
  NOT read `attributes.headers['X-Correlation-ID']` manually, and dedicated
  `set-correlation-id` sub-flows are **prohibited**.
- **TLS certificates and keystores** used by HTTP connectors MUST be stored in
  `src/main/resources/certs/`.

**Sub-flow mandate for `implementations/`:**

- **ALL named flow elements inside `src/main/mule/implementations/` MUST be
  declared as `<sub-flow>` elements, NOT `<flow>` elements.**
- Sub-flows inherit the calling flow's error handler and execution context,
  eliminating the need for redundant `<error-handler>` declarations in every
  implementation file. The ONLY `<flow>` elements permitted with an explicit
  error handler are the APIkit router entry flows in the main XML file
  (e.g., `sf-crm-system-api.xml`).
- `<sub-flow>` elements MUST NOT contain `<error-handler>` child elements;
  error handling is propagated from the calling `<flow>`.
- This rule applies to ALL sub-flows in `implementations/`, including but not
  limited to: entity collection sub-flows, by-id sub-flows, health check
  sub-flows, and validation sub-flows.

**Minimize `<flow-ref>` usage:**

- **`<flow-ref>` usage MUST be minimized.** Before adding a `<flow-ref>`,
  verify the logic cannot be inlined directly in the calling flow or sub-flow.
- `<flow-ref>` is ONLY appropriate for **genuinely reusable sub-flows** that
  are invoked from **two or more distinct call sites**. Using `<flow-ref>` to
  split single-use logic across files solely for organizational purposes is
  **PROHIBITED**.
- When logic is specific to one flow and not reused elsewhere, it MUST be
  inlined in that flow rather than extracted into a dedicated sub-flow with a
  single caller.

**Rationale**: Sub-flows in `implementations/` eliminate duplicate error
handler declarations and ensure consistent error propagation. Minimizing
`<flow-ref>` reduces indirection, makes flow logic easier to trace, and lowers
token consumption during code generation and review.

---

### Principle 4 — DataWeave & Transformation Standards

All data transformations MUST be written in **DataWeave 2.0**.

**DataWeave rules:**

- Transformations longer than **5 lines** MUST be extracted to a separate
  `.dwl` file. Inline DataWeave of 5 lines or fewer is acceptable.
- `.dwl` files MUST reside under `src/main/resources/dwl/`. Each endpoint group
  MAY have its own subfolder (e.g., `dwl/get-accounts/`).
- `.dwl` file names MUST follow kebab-case and describe the transformation.
- DataWeave scripts MUST declare an explicit `output` directive.
- `%dw 2.0` header line MUST be present in every script.
- **String interpolation MUST be preferred** over string concatenation with `++`
  for readability. Use `"Hello $(vars.name default '')"` instead of
  `"Hello " ++ (vars.name default '')`.
- Functions MUST be declared with `fun` keyword and named in camelCase.
- DataWeave MUST NOT make HTTP callouts or perform side effects.
- Pattern matching (`match`/`case`) MUST be used over nested `if-else` for
  more than two conditional branches.
- Null-safe operators (`default`, `?`, `?:`) MUST be used when accessing
  external payload fields where nullability cannot be guaranteed.

**Rationale**: The 5-line threshold and interpolation-first style keep inline
scripts readable and push complex logic into testable `.dwl` files sooner.

---

### Principle 5 — Testing Standards (MUnit & BAT)

**MUnit (unit and integration — build time):**

- Every flow and sub-flow MUST have at least one MUnit test suite.
- MUnit test suites MUST achieve ≥ **80% flow coverage** and **80% processor
  coverage**; the build MUST fail below this threshold.
- Each MUnit test MUST verify the happy-path and at least one error-path per
  declared error type.
- External connectors MUST be mocked using `munit-tools:mock-when`; live
  connector calls in MUnit tests are **prohibited**.
- MUnit suites MUST use **parameterized test cases** wherever the same flow
  logic needs to be validated across multiple input variants.
- Test fixture payloads MUST reside in `src/test/munit/resources/`.
- MUnit assertions MUST use `munit-tools:assert-that` with descriptive messages.
- MUnit suites MUST run as part of `mvn test`; suites skipped with `@Ignore`
  MUST carry a JIRA ticket reference.

**BAT (Blackbox API Testing — post-deploy):**

- Every Experience and Process API MUST have a BAT suite deployed to Anypoint
  Monitoring Functional Monitoring.
- BAT suites MUST cover all happy-path scenarios in the RAML spec.
- BAT tests MUST run every 15 minutes in production.
- BAT credentials MUST be stored in Anypoint Secrets Manager.

**Rationale**: Parameterized tests eliminate test duplication and ensure
consistent coverage across all input variants without exploding suite size.

---

### Principle 6 — Performance & Scalability Requirements

All Mule applications MUST meet the following performance baselines; exceptions
require a signed-off ADR.

**Response time SLAs (p95, Experience API layer):**

| Operation | Target | Maximum |
|-----------|--------|---------|
| Read (GET, sync) | ≤ 500 ms | 2 000 ms |
| Write (POST/PUT/PATCH, sync) | ≤ 1 000 ms | 5 000 ms |
| Bulk / batch | ≤ 30 s | 120 s |
| Async acknowledgement (202) | ≤ 200 ms | 500 ms |

**Rules:**

- HTTP Listener and Requester connection pools MUST be configured explicitly.
- Flows calling a downstream system MUST implement a timeout.
- Scatter-Gather MUST be used for parallel independent downstream calls.
- Streaming MUST be declared for payloads exceeding 1 000 records.
- Load and stress tests MUST run against UAT before production promotion.

**Rationale**: Explicit SLAs give QA clear pass/fail criteria.

---

### Principle 7 — Security & Configuration Management

**Credential and secret management:**

- ALL passwords, API keys, tokens, and certificates MUST be stored in
  **Anypoint Secrets Manager** (production) or as encrypted secure properties
  (non-production) using AES-256 or stronger.
- The encryption key MUST be injected at runtime via `-Dmule.encryptionKey`;
  it MUST NOT be committed to version control.
- Client credentials MUST be enforced via **Anypoint API Manager** client-id
  enforcement policy; bespoke header-checking in flow code is prohibited.

**Configuration rules:**

- Environment-specific values MUST be in `config-<env>.yaml`, selected via
  `mule.env` property.
- `config.yaml` MUST contain only non-sensitive baseline defaults.
- API Autodiscovery MUST be configured in `global.xml`; **the `apiId` value
  MUST be left empty (`""`) or set to the placeholder `"REPLACE_WITH_API_ID"`**.
- TLS context MUST be defined in `global.xml` with explicit protocol
  (`TLSv1.2` minimum); keystore files MUST reside in `certs/`.
- Dependency versions in `pom.xml` MUST be pinned; SNAPSHOT dependencies are
  prohibited in production.

**Rationale**: Empty autodiscovery ID prevents accidental environment
cross-contamination.

---

### Principle 8 — Error Handling & Observability

**Error handling rules:**

- A **global error handler** MUST be defined in `global.xml` and referenced by
  all top-level flows.
- The global error handler MUST include typed `on-error-propagate` handlers for:
  `HTTP:CONNECTIVITY`, `HTTP:TIMEOUT`, `HTTP:UNAUTHORIZED`, `HTTP:NOT_FOUND`,
  `VALIDATION:INVALID_INPUT` (or `APIKIT:BAD_REQUEST`), and an `ANY` catch-all.
- All error responses MUST follow the canonical error schema (`code`, `message`,
  `correlationId`, `timestamp`).
- Sensitive system details MUST NOT be forwarded to API consumers.
- Retry logic MUST use `until-successful` with explicit `maxRetries` and
  `millisBetweenRetries` from YAML config.

**Health check rules:**

- All APIs MUST expose `GET /api/v{N}/health` (unauthenticated) returning
  `200 OK`.
- The health check response MUST conform to the `HealthResponse` schema defined
  in the RAML spec (see P1).
- **Health checks MUST verify actual downstream connectivity**, not merely
  confirm the application is running.

**Logging rules:**

- Every inbound HTTP request MUST log at `INFO`: method, URI, response status.
- Connector errors MUST log at `ERROR` with sanitized upstream response.
- Sensitive data (PII, credentials) MUST be masked before logging.
- Structured JSON logging MUST be used in all non-local environments.
- `correlationId` MUST be included in every log entry.

**Monitoring rules:**

- All applications MUST emit custom metrics to Anypoint Monitoring.
- Alerts MUST be configured for error rate > 1% (warning) and > 5% (critical).

**Rationale**: Meaningful health checks enable automated incident detection.

---

### Principle 9 — Tooling & Automation Standards

**MuleSoft MCP DX Server rules:**

- When generating a new Mule application, `create_mule_project` MUST be used.
- When generating or modifying Mule flows, `generate_mule_flow` MUST be invoked.
- When creating an API spec project, `create_api_spec_project` MUST be used.
- When implementing a new API spec project, `implement_api_spec` MUST be used
  to generate the initial APIkit scaffolding.
- **When a RAML/OAS spec is updated**, `implement_api_spec` MUST be called again
  to re-scaffold the APIkit flows before any manual implementation changes.
- When deploying, `deploy_mule_application` MUST be used.
- When managing API instances, `create_and_manage_api_instances` MUST be used.
- When publishing assets, `create_and_manage_assets` MUST be used.

**Correlation ID:**

- Mule automatically assigns and propagates a correlation ID to every message.
- **Dedicated `set-correlation-id` sub-flows are prohibited.**
- Flows MUST NOT extract `X-Correlation-ID` from `attributes.headers` to set a
  variable. Use `#[correlationId]` directly in loggers and response headers.

**Token efficiency rules:**

- Agents MUST prefer bulk tool operations over repeated single-file writes.
- Agents MUST NOT re-read files already available in the current context.
- Redundant tool calls with identical arguments are a quality violation.

**Rationale**: DX Server tools and Mule's built-in correlation ID propagation
eliminate unnecessary scaffolding, sub-flows, and token-expensive workarounds.

---

### Principle 10 — Documentation Standards

All Mule integration projects MUST maintain a `docs/` folder at the project
root that is created and updated upon project completion and with every
significant change.

**Required documentation artifacts:**

- **`docs/AllEvents.md`**: MUST contain a **MermaidJS sequence diagram** for
  every significant flow/event in the application.
- **`docs/PRD.md`**: Product Requirements Document covering business context,
  user personas, functional and non-functional requirements.
- **`docs/TDD.md`**: Technical Design Document covering architecture, system
  connections, data model, authentication, error handling, and deployment.
- **`docs/Mapping.xlsx`**: Spreadsheet tracking all field-level mappings.

**Documentation timing rules:**

- The `docs/` folder MUST be created when the first endpoint is implemented.
- `docs/AllEvents.md` MUST be updated whenever a new flow or sub-flow is added.
- `docs/Mapping.xlsx` MUST be updated whenever a DataWeave mapping changes.
- `docs/PRD.md` and `docs/TDD.md` MUST be reviewed at each major version release.

**Rationale**: Living documentation co-located with the codebase ensures that
architecture decisions, data mappings, and event flows remain discoverable and
auditable without external wiki dependency.

---

## Governance

### Amendment Procedure

1. Any team member may propose a constitution amendment by opening a pull
   request that modifies `.specify/memory/constitution.md`.
2. The proposal MUST include a completed Sync Impact Report and increment
   `CONSTITUTION_VERSION`.
3. The pull request requires **two approvals**: one from the Integration
   Architecture lead and one from the QA/Testing lead.
4. Breaking changes (MAJOR) additionally require Product Owner sign-off and
   a minimum 2-sprint transition window for consuming teams.
5. Emergency amendments may be merged with one approval but MUST be ratified
   within 5 business days.
6. All accepted amendments MUST update `Last Amended` in ISO 8601 format.

### Versioning Policy

| Change Type | Bump | Examples |
|-------------|------|---------|
| Backward-incompatible removal or redefinition | **MAJOR** | Removing a principle |
| New principle or material expansion | **MINOR** | Adding a rule to P3 |
| Clarifications, wording, typo fixes | **PATCH** | Rewording without meaning change |

### Compliance Review

- Constitution compliance MUST be verified in every pull request.
- A full audit MUST be conducted at the start of each program increment (PI).
- Audit findings MUST be tracked as JIRA issues resolved within one sprint.
- Automated linting rules MUST be encoded in CI/CD to surface violations early.

---

## References

- [MuleSoft Documentation](https://docs.mulesoft.com/general/)
- [RAML 1.0 Specification](https://github.com/raml-org/raml-spec/blob/master/versions/raml-10/raml-10.md/)
- [Anypoint Exchange](https://www.mulesoft.com/exchange/)
- [MUnit Documentation](https://docs.mulesoft.com/munit/latest/)
- [MUnit Parameterized Tests](https://docs.mulesoft.com/munit/latest/parameterized)
- [DataWeave 2.0 Reference](https://docs.mulesoft.com/dataweave/latest/)
- [Anypoint Monitoring](https://docs.mulesoft.com/monitoring/)
- [Anypoint Secrets Manager](https://docs.mulesoft.com/anypoint-security/secrets-manager)
- [API-Led Connectivity Whitepaper](https://www.mulesoft.com/resources/api/api-led-connectivity)
- [Secure Properties Module](https://docs.mulesoft.com/mule-runtime/latest/secure-configuration-properties)
- [MermaidJS Sequence Diagrams](https://mermaid.js.org/syntax/sequenceDiagram.html)
