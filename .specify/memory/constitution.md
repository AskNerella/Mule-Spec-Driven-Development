<!--
SYNC IMPACT REPORT
==================
Version change: 1.1.0 → 1.2.0 (MINOR: multiple principles updated + P10 added)
Modified principles:
  - P3 Code Quality: implementations/ folder, global.xml naming, flow reuse,
    global properties, Mule Runtime 4.11.0 requirement
  - P4 DataWeave: 5-line threshold (was 20), string interpolation style
  - P5 Testing: MUnit parameterized tests mandatory
  - P7 Security: certs/ folder, AutoDiscovery apiId empty
  - P8 Observability: health check must verify downstream connectivity
  - P9 Tooling: correlation ID auto-managed; no sub-flow needed
Added sections:
  - Principle 10: Documentation Standards
Removed sections: N/A
Templates requiring updates:
  ✅ .specify/templates/plan-template.md (P10 checklist item added, v updated)
  ✅ .specify/templates/tasks-template.md (P10 documentation phase added)
  ✅ .specify/templates/spec-template.md (no mandatory section changes)
Follow-up TODOs:
  - RATIFICATION_DATE preserved as 2026-07-15.
  - Existing sf-crm-system-api project files should be updated to align with
    P3 changes (rename global-configs.xml → global.xml, move flows to
    implementations/, add certs/ folder, update DWL threshold).
-->

# MuleSoft Application — Project Constitution

**Version**: 1.2.0
**Ratification Date**: 2026-07-15
**Last Amended**: 2026-07-16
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
          <resource>-<verb>.xml      # One file per endpoint group
        <main-flow>.xml              # APIkit router entry point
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
  property elements. The file MUST be named **`global.xml`** — not
  `global-configs.xml` or any other variant.
- `global.xml` MUST declare **global properties** for `mule.env` and
  `mule.encryptKey` to make these values available throughout the application
  without requiring system property injection at every reference point.
- Flows MUST NOT exceed **15 processors** (excluding error handlers). Extract
  logic into sub-flows or private flows.
- Magic values MUST be externalized to YAML config.
- All flows with an HTTP Listener MUST use **APIkit Router**; manual HTTP routing
  by `when` expression is prohibited for REST APIs.
- `doc:name` MUST be provided on every processor; generic defaults are not
  acceptable.
- Dead flows MUST be removed before merging.
- **Before implementing a new flow**, developers MUST first check whether an
  existing flow or sub-flow in the project already serves the same purpose and
  can be reused via `<flow-ref>`. Duplicate flows that perform identical logic
  are a code-quality violation. Be consciously flow-count minimal.
- **Correlation ID** is automatically managed by the Mule runtime. Flows MUST
  NOT read `attributes.headers['X-Correlation-ID']` manually, and dedicated
  `set-correlation-id` sub-flows are **prohibited**. Use
  `#[correlationId]` or `#[vars.correlationId]` if the value is needed in log
  messages or response headers; Mule propagates it automatically.
- **TLS certificates and keystores** used by HTTP connectors MUST be stored in
  `src/main/resources/certs/`. References in `global.xml` MUST use relative
  paths from `src/main/resources/` (e.g., `certs/server.jks`). Certificates
  MUST NOT be committed in plaintext; keystores MUST be password-protected and
  the password stored in Secrets Manager / secure properties.

**Rationale**: Consistent structure, flow reuse discipline, and automatic
correlation ID management reduce cognitive load, token consumption, and
operational incidents.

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
  `"Hello " ++ (vars.name default '')`. The `++` operator is permitted only
  where interpolation would produce less readable code (e.g., complex ternary
  branches in the middle of a string).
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
- MUnit suites MUST use **parameterized test cases** (`munit:parameterized`
  / `munit:parameters`) wherever the same flow logic needs to be validated
  across multiple input variants (e.g., different filter combinations, sort
  fields, or error codes). Refer to:
  https://docs.mulesoft.com/munit/latest/parameterized
  Duplicating nearly-identical test cases without parameterization is a
  code-quality violation.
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

- HTTP Listener and Requester connection pools MUST be configured explicitly;
  defaults MUST NOT be left for production.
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
  MUST be left empty (`""`) or set to the placeholder `"REPLACE_WITH_API_ID"`**
  so that it is always supplied at deployment time via properties and never
  hardcoded in source control.
- TLS context MUST be defined in `global.xml` with explicit protocol
  (`TLSv1.2` minimum); keystore files MUST reside in `certs/` (see P3).
- Dependency versions in `pom.xml` MUST be pinned; SNAPSHOT dependencies are
  prohibited in production.

**Rationale**: Empty autodiscovery ID prevents accidental environment cross-
contamination and ensures each deployment registers against the correct API
Manager instance.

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

- All APIs MUST expose `GET /api/v{N}/health` returning `200 {"status":"UP"}`
  when healthy.
- **Health checks MUST verify actual downstream connectivity**, not merely
  confirm the application is running:
  - **Experience API**: MUST call the Process API's health endpoint and include
    its status in the response.
  - **Process API**: MUST call each System API's health endpoint it depends on.
  - **System API**: MUST verify connector or HTTP connectivity to the backend
    system (e.g., execute a lightweight Salesforce query, ping the database).
  - A health check that only returns `{"status":"UP"}` without verifying
    downstream systems is a compliance violation.

**Logging rules:**

- Every inbound HTTP request MUST log at `INFO`: method, URI, response status.
- Connector errors MUST log at `ERROR` with sanitized upstream response.
- Sensitive data (PII, credentials) MUST be masked before logging.
- Structured JSON logging MUST be used in all non-local environments.
- `correlationId` MUST be included in every log entry; Mule provides this
  automatically — do not construct it manually.

**Monitoring rules:**

- All applications MUST emit custom metrics to Anypoint Monitoring.
- Alerts MUST be configured for error rate > 1% (warning) and > 5% (critical).

**Rationale**: Meaningful health checks enable automated incident detection.
A health endpoint that always returns UP without checking dependencies is
misleading and increases MTTR.

---

### Principle 9 — Tooling & Automation Standards

**MuleSoft MCP DX Server rules:**

- When generating a new Mule application, `create_mule_project` MUST be used.
- When generating or modifying Mule flows, `generate_mule_flow` MUST be invoked.
- When creating an API spec project, `create_api_spec_project` MUST be used.
- When implementing an API spec, `implement_api_spec` MUST be used.
- When deploying, `deploy_mule_application` MUST be used.
- When managing API instances, `create_and_manage_api_instances` MUST be used.
- When publishing assets, `create_and_manage_assets` MUST be used.
- DX Server tools take precedence over manual file operations; exceptions MUST
  be documented.

**Correlation ID:**

- Mule automatically assigns and propagates a correlation ID to every message
  throughout the flow, sub-flows, and across async boundaries.
- **Dedicated `set-correlation-id` sub-flows are prohibited**; they add
  processors, consume tokens, and duplicate runtime behaviour.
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
  every significant flow/event in the application. Each diagram MUST show:
  - The triggering consumer/system
  - All downstream systems called
  - Error paths and retry behaviour
  - Example:
    ```mermaid
    sequenceDiagram
      Consumer->>ExperienceAPI: GET /orders
      ExperienceAPI->>ProcessAPI: GET /process/orders
      ProcessAPI->>SystemAPI: GET /system/orders
      SystemAPI->>Salesforce: SOQL query
      Salesforce-->>SystemAPI: results
      SystemAPI-->>ProcessAPI: mapped response
      ProcessAPI-->>ExperienceAPI: enriched response
      ExperienceAPI-->>Consumer: 200 OK
    ```

- **`docs/PRD.md`**: Product Requirements Document covering:
  - Business context and problem statement
  - User personas and consumer types
  - Functional requirements per API tier
  - Non-functional requirements (SLAs, availability, compliance)
  - Out-of-scope items
  - Open questions and decisions

- **`docs/TDD.md`**: Technical Design Document covering:
  - Architecture overview (tier diagram)
  - System connections and external dependencies
  - Data model and entity mappings (Salesforce/backend field → API response field)
  - Authentication and security design
  - Error handling strategy
  - Deployment architecture (CloudHub / Runtime Fabric, worker sizing)
  - DataWeave transformation notes

- **`docs/Mapping.xlsx`**: Spreadsheet tracking all field-level mappings from
  consumer request → intermediate transformations → triggering system. MUST
  include columns: Source Field, Source Type, Target Field, Target Type,
  Transformation Rule, DWL File, Notes. Updated whenever mappings change.

**Documentation timing rules:**

- The `docs/` folder MUST be created when the first endpoint is implemented.
- `docs/AllEvents.md` MUST be updated whenever a new flow or sub-flow is added.
- `docs/Mapping.xlsx` MUST be updated whenever a DataWeave mapping changes.
- `docs/PRD.md` and `docs/TDD.md` MUST be reviewed and updated at each major
  version release.

**Rationale**: Living documentation co-located with the codebase ensures that
architecture decisions, data mappings, and event flows remain discoverable and
auditable without external wiki dependency.

---

## Governance

### Amendment Procedure

1. Any team member may propose a constitution amendment by opening a pull
   request that modifies `.specify/memory/constitution.md`.
2. The proposal MUST include a completed Sync Impact Report (update the HTML
   comment at the top of the file) and increment `CONSTITUTION_VERSION`.
3. The pull request requires **two approvals**: one from the Integration
   Architecture lead and one from the QA/Testing lead.
4. Breaking changes (MAJOR) additionally require Product Owner sign-off and
   a minimum 2-sprint transition window for consuming teams.
5. Emergency amendments may be merged with one approval but MUST be ratified
   within 5 business days.
6. All accepted amendments MUST update `LAST_AMENDED_DATE` in ISO 8601 format.

### Versioning Policy

| Change Type | Bump | Examples |
|-------------|------|---------|
| Backward-incompatible removal or redefinition | **MAJOR** | Removing a principle |
| New principle or material expansion | **MINOR** | Adding P10, new mandatory rule |
| Clarifications, wording, typo fixes | **PATCH** | Rewording without meaning change |

### Compliance Review

- Constitution compliance MUST be verified in every pull request template.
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
