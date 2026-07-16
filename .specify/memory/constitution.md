Version change: N/A (initial adoption) → 1.0.0
Modified principles: N/A — first ratification
Added sections:
  - Principle 1: API-First Design & RAML Specification Standards
  - Principle 2: API-Led Connectivity Architecture
  - Principle 3: Code Quality & Project Structure Standards
  - Principle 4: DataWeave & Transformation Standards
  - Principle 5: Testing Standards (MUnit & BAT)
  - Principle 6: Performance & Scalability Requirements
  - Principle 7: Security & Configuration Management
  - Principle 8: Error Handling & Observability
Removed sections: N/A
Templates requiring updates:
  ✅ .specify/templates/constitution-template.md (created)
  ✅ .specify/templates/plan-template.md (pending — created in this run)
  ✅ .specify/templates/spec-template.md (pending — created in this run)
  ✅ .specify/templates/tasks-template.md (pending — created in this run)
Follow-up TODOs:
  - RATIFICATION_DATE set to 2026-07-15 (today); update if a prior governance date applies.
-->
<!--
SYNC IMPACT REPORT
Version change: 1.0.0 → 1.1.0 (MINOR: new principle added)
Modified principles: N/A
Added sections:
  - Principle 9: Tooling & Automation Standards (MCP DX Server + token efficiency)
Removed sections: N/A
Templates requiring updates:
  ✅ .specify/templates/plan-template.md (P9 checklist item added — v1.1.0)
  ✅ .specify/templates/tasks-template.md (Phase 1 tooling task added — v1.1.0)
  ✅ .specify/templates/spec-template.md (no mandatory section changes required)
Follow-up TODOs:
  - RATIFICATION_DATE preserved as 2026-07-15 (original adoption date).
-->
==================
Version change: N/A (initial adoption) → 1.0.0
Modified principles: N/A — first ratification
Added sections:
  - Principle 1: API-First Design & RAML Specification Standards
  - Principle 2: API-Led Connectivity Architecture
  - Principle 3: Code Quality & Project Structure Standards
  - Principle 4: DataWeave & Transformation Standards
  - Principle 5: Testing Standards (MUnit & BAT)
  - Principle 6: Performance & Scalability Requirements
  - Principle 7: Security & Configuration Management
  - Principle 8: Error Handling & Observability
Removed sections: N/A
Templates requiring updates:
  ✅ .specify/templates/constitution-template.md (created)
  ✅ .specify/templates/plan-template.md (pending — created in this run)
  ✅ .specify/templates/spec-template.md (pending — created in this run)
  ✅ .specify/templates/tasks-template.md (pending — created in this run)
Follow-up TODOs:
  - RATIFICATION_DATE set to 2026-07-15 (today); update if a prior governance date applies.
-->

# MuleSoft Application — Project Constitution

**Version**: 1.1.0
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
- Request and response bodies MUST include at least one `example` (inline or
  `!include`d from `examples/`).
- API versioning MUST appear in the URI as `/v{major}` (e.g., `/api/v1`). Minor
  and patch changes MUST remain backward-compatible and do not require a URI bump.
- The `#%RAML 1.0` root block MUST include: `title`, `version`, `baseUri`,
  `description`, `mediaType`, and `securitySchemes`.
- All query parameters and headers MUST declare `type`, `required`, and
  `description`.
- RAML specs MUST be published to **Anypoint Exchange** before the implementing
  Mule application is deployed to any non-local environment.
- Breaking changes to a published RAML spec (removal of fields, type changes,
  URI changes) MUST increment the major version and follow the amendment
  procedure in the Governance section.

**Rationale**: An API-first approach decouples consumer contracts from internal
implementation details, enables parallel development across teams, and ensures
Exchange discoverability before any code is written. Traits and type reuse
prevent spec drift and reduce review surface area.

---

### Principle 2 — API-Led Connectivity Architecture

All integration solutions MUST follow the **API-led connectivity** pattern,
organizing Mule applications into three distinct tiers:

| Tier | Responsibility | Project Name Suffix |
|------|---------------|---------------------|
| **System API** | Thin, direct access to a single backend system (ERP, CRM, DB, SaaS). Contains no business logic beyond what is needed to map the backend protocol. | `-system-api` |
| **Process API** | Orchestrates two or more System APIs; encapsulates all business logic and cross-system transformations. | `-process-api` |
| **Experience API** | Tailors aggregated data for a specific consumer channel (mobile app, web portal, B2B partner). | `-exp-api` |

**Architecture rules:**

- Each tier MUST be a **separately deployable** Mule application with its own
  RAML spec, Exchange asset, and CI/CD pipeline.
- Cross-tier calls MUST go through the published HTTP/HTTPS endpoint; direct
  Java invocation or shared classpath coupling between tiers is **prohibited**.
- A Process API MUST NOT call another Process API directly; if fan-out across
  Process APIs is needed, introduce an orchestrating Experience API.
- System APIs MUST be idempotent for all mutating operations where the upstream
  system provides idempotency keys or equivalent mechanisms.
- All inter-tier communication in staging and production MUST use HTTPS with
  TLS 1.2 or higher; mutual TLS MUST be used in production.
- Anypoint Exchange MUST contain the published API spec for every tier before
  that tier is consumed by another.

**Rationale**: Tier separation enables independent scaling, team ownership per
system, and reuse of System APIs across unrelated Process APIs. Enforcing HTTP
boundaries prevents tight coupling that makes future refactoring costly.

---

### Principle 3 — Code Quality & Project Structure Standards

**Required project layout** (Mule Maven standard):

```
<project-name>/
  src/
    main/
      mule/
        global.xml                  # Connectors, global error handler, properties
        implementation.xml          # APIkit router + top-level flows only
        <resource>-<verb>.xml       # One file per endpoint group
      resources/
        config/
          config.yaml               # Baseline config (non-secret defaults)
          config-dev.yaml           # Dev environment overrides
          config-uat.yaml           # UAT overrides
          config-prod.yaml          # Prod overrides
        dwl/                        # External DataWeave (.dwl) files
        api/                        # RAML spec + types + examples
    test/
      munit/
        <resource>-<verb>-test.xml  # MUnit suite per implementation file
        resources/                  # Mock payloads and fixture data
  pom.xml
  mule-artifact.json
```

**Naming conventions — enforced at code review:**

| Artifact | Convention | Example |
|----------|-----------|---------|
| Mule project | kebab-case | `orders-process-api` |
| Flow name | kebab-case, `<verb>-<resource>-flow` | `get-orders-flow` |
| Sub-flow name | kebab-case, descriptive verb phrase | `validate-order-payload` |
| Private flow | kebab-case, `<action>-private-flow` | `enrich-customer-private-flow` |
| Connector operation `doc:name` | `<system>:<actionEntity>` camelCase | `sf:queryAccounts` |
| DataWeave variable | camelCase | `rawOrderPayload` |
| DataWeave function | camelCase, verb-first | `formatISODate` |
| YAML property key | dot-separated camelCase | `http.port`, `sfdc.username` |

**Code quality rules:**

- Each Mule XML file MUST contain flows related to a **single endpoint group or
  concern**; no "catch-all" implementation files with unrelated flows.
- `global.xml` MUST be the single home for all connector configs, global error
  handlers, object stores, caching strategies, and API Autodiscovery elements.
  No connector config elements are permitted in implementation files.
- Flows MUST NOT exceed **15 processors** (excluding error handlers). Extract
  logic into sub-flows or private flows.
- Magic values (timeouts, retry counts, limits) MUST be externalized to YAML
  config; no literals hardcoded in flow processors.
- All flows with an HTTP Listener MUST use **APIkit Router**; manual HTTP
  routing by `when` expression is prohibited for REST APIs.
- `doc:name` MUST be provided on every processor; generic defaults such as
  "Transform Message" or "Logger" are not acceptable.
- Dead flows (no inbound source, not referenced as a sub-flow) MUST be removed
  before merging.

**Rationale**: Consistent structure reduces cognitive load during onboarding and
code review. Enforcing single-responsibility per file keeps diff sizes small and
merge conflicts rare. The 15-processor limit prevents flows from becoming
unmaintainable monoliths.

---

### Principle 4 — DataWeave & Transformation Standards

All data transformations MUST be written in **DataWeave 2.0**. Custom Java
classes, Groovy scripts, and MEL expressions are prohibited in Mule 4 projects.

**DataWeave rules:**

- Transformations longer than **20 lines** MUST be extracted to a separate
  `.dwl` file under `src/main/resources/dwl/` and referenced with
  `resource: "dwl/<filename>.dwl"`.
- `.dwl` file names MUST follow kebab-case and describe the output
  (e.g., `map-order-to-salesforce-account.dwl`).
- DataWeave scripts MUST declare an explicit `output` directive
  (e.g., `output application/json`); implicit output type reliance is
  prohibited.
- `%dw 2.0` header line MUST be present in every script.
- Functions must be declared with `fun` keyword and named in camelCase; lambda
  expressions assigned to `var` SHOULD be avoided for reusable logic.
- DataWeave MUST NOT make HTTP callouts or perform side effects; use Mule
  processors for I/O.
- Pattern matching (`match` / `case`) MUST be used in preference to nested
  `if-else` chains when handling more than two conditional branches.
- Null-safe operators (`default`, `?`, `?:`) MUST be used when accessing fields
  from external payloads where nullability cannot be guaranteed.
- All DataWeave unit tests MUST use the DataWeave Playground or be covered via
  MUnit mock payloads; untested transformations MUST NOT be merged.

**Rationale**: Centralised `.dwl` files are independently testable, version-
controlled artifacts. Explicit output directives and null-safety eliminate the
most common classes of runtime ClassCastException and NullPointerException.

---

### Principle 5 — Testing Standards (MUnit & BAT)

**MUnit (unit and integration — build time):**

- Every flow and sub-flow in `src/main/mule/` MUST have at least one
  corresponding MUnit test suite in `src/test/munit/`.
- MUnit test suites MUST achieve a minimum **80% flow coverage** and **80%
  processor coverage**; the build MUST fail if coverage drops below this
  threshold (enforced via `munit-maven-plugin` config in `pom.xml`).
- Each MUnit test MUST verify:
  - The happy-path (valid input → expected output and HTTP status).
  - At least one error-path per declared error type (e.g., connectivity failure,
    validation error).
- External connectors (Salesforce, DB, HTTP) MUST be mocked using
  `munit-tools:mock-when`; live connector calls in MUnit tests are prohibited.
- Test fixture payloads MUST reside in `src/test/munit/resources/` and be
  loaded via `munit-tools:set-payload` or `munit-tools:set-variable`.
- MUnit assertions MUST use `munit-tools:assert-that` with descriptive failure
  messages; bare `<munit:assert-equals>` without a message attribute is
  prohibited.
- MUnit suites MUST run as part of the standard `mvn test` phase; suites skipped
  with `@Ignore` MUST carry a JIRA ticket reference in the annotation comment.

**BAT (Blackbox API Testing — post-deploy):**

- Every Experience and Process API MUST have a BAT (Blackbox API Testing)
  suite deployed to Anypoint Monitoring > Functional Monitoring.
- BAT suites MUST cover all documented happy-path scenarios in the RAML spec.
- BAT tests MUST run on a schedule (minimum: every 15 minutes in production).
- BAT test credentials MUST be stored as Anypoint Secrets Manager entries;
  plaintext credentials in `.dwl` BAT files are **prohibited**.

**Rationale**: Mandatory coverage thresholds and mock-only MUnit tests keep the
build fast and deterministic. BAT tests catch regressions in deployed
environments that unit tests cannot detect.

---

### Principle 6 — Performance & Scalability Requirements

All Mule applications MUST meet the following performance baselines; exceptions
require a signed-off Architecture Decision Record (ADR).

**Response time SLAs (measured at the Experience API layer, p95):**

| Operation Type | Target | Maximum |
|---------------|--------|---------|
| Read (GET, synchronous) | ≤ 500 ms | 2 000 ms |
| Write (POST/PUT/PATCH, synchronous) | ≤ 1 000 ms | 5 000 ms |
| Bulk / batch operation | ≤ 30 s | 120 s |
| Async acknowledgement (202 pattern) | ≤ 200 ms | 500 ms |

**Throughput and concurrency rules:**

- HTTP Listener thread pool and max concurrency MUST be configured explicitly in
  `global.xml`; default Mule thread settings MUST NOT be left as-is for
  production applications.
- HTTP Requester connection pools MUST set `maxConnections`, `connectionIdleTimeout`,
  and `responseTimeout` values in `global.xml`; open-ended pools are prohibited.
- Flows that call a downstream system MUST implement a **timeout**
  (HTTP Requester `responseTimeout` or Until-Successful with timeout);
  unbounded waits are prohibited.
- Scatter-Gather MUST be used for parallel independent downstream calls;
  sequential calls to independent systems are a code-quality violation.
- For operations processing more than 1 000 records, a **streaming strategy**
  (repeatable file-store or streaming) MUST be declared on the HTTP Listener or
  source connector to prevent full payload materialisation in memory.
- Caching strategies MUST be applied to idempotent downstream calls with stable
  data (TTL ≤ data-staleness SLA agreed with the business); Object Store or
  in-memory cache via `ee:cache` scope MUST be preferred over third-party
  caching libraries.
- Applications MUST declare `maxHeapSize` and worker sizing in
  `mule-artifact.json`; under-specified workers in CloudHub are a deployment
  blocker.
- Load and stress tests MUST be executed against the UAT environment before any
  new API version is promoted to production; results MUST be attached to the
  release ticket.

**Rationale**: Explicit SLAs give QA clear pass/fail criteria. Enforced timeouts
and streaming prevent cascading failures and OOM errors under peak load.
Scatter-Gather avoids artificial serialisation of independent I/O operations.

---

### Principle 7 — Security & Configuration Management

All Mule applications MUST follow a security-first posture. No credential,
secret, or environment-specific value may be embedded in source code.

**Credential and secret management:**

- ALL passwords, API keys, tokens, client secrets, and certificates MUST be
  stored in **Anypoint Secrets Manager** (production) or as encrypted secure
  properties (non-production).
- Secure properties MUST use the `secure-properties` module with AES-256 or
  stronger encryption; plaintext secrets in any config file are a **critical**
  violation that blocks merge.
- The encryption key MUST be injected at runtime via a CloudHub/Runtime Manager
  property (`-Dmule.encryptionKey`); it MUST NOT be committed to version control.
- Client credentials for API consumers MUST be enforced via **Anypoint API
  Manager** client-id enforcement policy; bespoke header-checking in flow code
  is prohibited.

**Configuration management rules:**

- Environment-specific values (URLs, ports, timeouts, feature flags) MUST be
  stored in `config-<env>.yaml` files and selected at startup via the
  `mule.env` system property.
- `config.yaml` MUST contain only non-sensitive baseline defaults; it MUST be
  safe to commit to version control.
- Properties MUST be referenced in flows as `${property.key}`; duplicate
  property definitions across files that shadow each other are a configuration
  violation.
- API Autodiscovery MUST be configured in `global.xml` for every API deployed
  to a managed environment; `apiId` MUST be stored in `config-<env>.yaml`, not
  hardcoded.
- TLS context for HTTPS listeners and requesters MUST be defined in `global.xml`
  with explicit protocol (`TLSv1.2` minimum) and cipher suite restrictions.
- Dependency versions in `pom.xml` MUST be pinned; SNAPSHOT dependencies are
  prohibited in production builds.

**Rationale**: Centralised secret management eliminates credential leakage in
logs and VCS history. Environment-scoped YAML files make promotion pipelines
predictable and auditable.

---

### Principle 8 — Error Handling & Observability

All Mule applications MUST implement structured error handling and emit
sufficient observability signals for operational monitoring.

**Error handling rules:**

- A **global error handler** MUST be defined in `global.xml` and referenced by
  all top-level flows; flows without an error handler reference are a
  code-quality violation.
- The global error handler MUST include typed `on-error-propagate` and
  `on-error-continue` handlers for at minimum:
  - `HTTP:CONNECTIVITY`, `HTTP:TIMEOUT`, `HTTP:UNAUTHORIZED`, `HTTP:NOT_FOUND`
  - `VALIDATION:INVALID_INPUT` (or equivalent APIkit `BAD_REQUEST`)
  - `ANY` catch-all (last handler)
- All error responses MUST follow the canonical error schema defined in the
  RAML spec (fields: `code`, `message`, `correlationId`, `timestamp`).
- Sensitive system error messages (stack traces, SQL errors, internal host names)
  MUST NOT be forwarded to API consumers; sanitize before responding.
- Retry logic MUST use `until-successful` with explicit `maxRetries` and
  `millisBetweenRetries` sourced from YAML config; exponential back-off is
  RECOMMENDED for external HTTP calls.
- Circuit-breaker patterns MUST be implemented for System API calls to
  high-latency or unstable downstream systems.

**Logging rules:**

- Every inbound HTTP request MUST log at `INFO` level: correlation ID, HTTP
  method, URI, and response status code.
- Connector errors MUST log at `ERROR` level with: correlation ID, error type,
  error description, and upstream response (sanitized).
- Sensitive data (PII, payment card numbers, passwords) MUST be masked in log
  output using a DataWeave masking function before the `logger` processor.
- Structured JSON logging MUST be used in all non-local environments; plain-text
  logging is only acceptable in local/dev mode.
- A correlation ID (`correlationId`) MUST be propagated through all inter-tier
  calls via the `X-Correlation-ID` HTTP header; it MUST be generated at the
  Experience API entry point if not supplied by the consumer.

**Monitoring rules:**

- All applications MUST emit custom metrics to Anypoint Monitoring for:
  success rate, error rate, and p95 response time per endpoint.
- Alerts MUST be configured in Anypoint Monitoring for error rate > 1% (warning)
  and > 5% (critical) over any 5-minute rolling window.
- Application health checks MUST be exposed on `GET /api/v1/health` returning
  `200 OK` with `{"status": "UP"}` when healthy.

**Rationale**: Structured error handling prevents information leakage, provides
consistent consumer-facing contracts, and enables SRE teams to diagnose
incidents from log data alone. Mandatory correlation IDs make distributed
tracing feasible across all API tiers.

---

### Principle 9 — Tooling & Automation Standards

When building, generating, or scaffolding MuleSoft projects and integration
artifacts, AI agents and developers MUST prefer platform-native tools over
manual file creation.

**MuleSoft MCP DX Server rules:**

- When generating a new Mule application, the `create_mule_project` tool from
  the MuleSoft MCP DX Server (`mulesoft-dx`) MUST be used; manually creating
  `pom.xml`, `mule-artifact.json`, and source directory trees file-by-file is
  **prohibited** when the DX Server is available and applicable.
- When generating or modifying Mule flows, sub-flows, or XML configurations,
  the `generate_mule_flow` tool MUST be invoked; manually authoring individual
  processor XML elements without the DX Server is prohibited unless the tool
  is unavailable or the change is a targeted single-line patch.
- When creating an API spec project, `create_api_spec_project` MUST be used
  instead of manually scaffolding RAML/OAS directory structures.
- When implementing an API spec into a Mule project, `implement_api_spec` MUST
  be used to generate APIkit-based flows; manual `implementation.xml` authoring
  is prohibited.
- When deploying to CloudHub 2.0 or Runtime Fabric, `deploy_mule_application`
  MUST be used; manual CloudHub REST API calls are prohibited.
- When creating or managing API instances in API Manager,
  `create_and_manage_api_instances` MUST be used.
- When publishing assets to Anypoint Exchange, `create_and_manage_assets` MUST
  be used.
- When running the application locally for testing, `run_local_mule_application`
  MUST be used to start the runtime; manual classpath assembly is prohibited.
- DX Server tools take precedence over equivalent manual file operations in all
  scenarios; exceptions MUST be documented with a justification comment.

**Token efficiency rules:**

- AI agents MUST minimise token consumption by preferring bulk tool operations
  over repeated single-file writes; a single `generate_mule_flow` call MUST be
  preferred over multiple sequential `write_to_file` calls that produce the
  same result.
- When reading project context, agents SHOULD use targeted `read_file` and
  `search_files` calls rather than loading entire directory trees;
  `get_workspace_info` MUST be called at most once per session.
- Agents MUST NOT re-read files whose content is already available in the
  current conversation context.
- Redundant tool calls (invoking the same tool with identical arguments within
  the same task) are a quality violation and MUST be avoided.

**Rationale**: MuleSoft MCP DX Server tools handle dependency resolution,
boilerplate generation, runtime version management, and platform API interaction
in a single call, replacing dozens of manual file-write operations. This
dramatically reduces token consumption, eliminates copy-paste errors in
scaffolding, and keeps generated artifacts consistent with the platform's latest
conventions without requiring the agent to maintain knowledge of every
boilerplate detail.

---

## Governance

### Amendment Procedure

1. Any team member may propose a constitution amendment by opening a pull
   request that modifies `.specify/memory/constitution.md`.
2. The proposal MUST include a completed Sync Impact Report (update the HTML
   comment at the top of the file) and increment `CONSTITUTION_VERSION` per
   the versioning policy below.
3. The pull request requires **two approvals**: one from the Integration
   Architecture lead and one from the QA/Testing lead.
4. Breaking changes (MAJOR version bump) additionally require sign-off from
   the Product Owner and notification to all consuming teams with a minimum
   2-sprint transition window.
5. Emergency amendments (critical security fixes) may be merged with one
   approval but MUST be ratified by the Architecture lead within 5 business
   days.
6. All accepted amendments MUST update `LAST_AMENDED_DATE` to the merge date
   in ISO 8601 format (`YYYY-MM-DD`).

### Versioning Policy

Constitution version follows **Semantic Versioning (SemVer)**:

| Change Type | Version Bump | Examples |
|-------------|-------------|---------|
| Backward-incompatible removal or redefinition of a principle | **MAJOR** (X.0.0) | Removing a principle, changing a MUST to MUST NOT |
| New principle or section; material expansion of existing guidance | **MINOR** (x.Y.0) | Adding a new principle, adding mandatory fields |
| Clarifications, wording fixes, typo corrections, non-semantic refinements | **PATCH** (x.y.Z) | Fixing a typo, rewording without meaning change |

The current version MUST always be reflected in the document header and in the
Sync Impact Report HTML comment.

### Compliance Review

- Constitution compliance MUST be verified as a checklist item in every pull
  request template (`.github/PULL_REQUEST_TEMPLATE.md`).
- A full compliance audit MUST be conducted at the start of each program
  increment (PI) or quarterly, whichever is more frequent.
- Audit findings MUST be tracked as JIRA issues with `constitution-compliance`
  label and resolved within one sprint of discovery.
- Automated linting rules (naming conventions, coverage thresholds, forbidden
  patterns) MUST be encoded in the CI/CD pipeline to surface violations before
  human review.

---

## References

- [MuleSoft Documentation](https://docs.mulesoft.com/general/)
- [RAML 1.0 Specification](https://github.com/raml-org/raml-spec/blob/master/versions/raml-10/raml-10.md/)
- [Anypoint Exchange](https://www.mulesoft.com/exchange/)
- [MUnit Documentation](https://docs.mulesoft.com/munit/latest/)
- [DataWeave 2.0 Reference](https://docs.mulesoft.com/dataweave/latest/)
- [Anypoint Monitoring](https://docs.mulesoft.com/monitoring/)
- [Anypoint Secrets Manager](https://docs.mulesoft.com/anypoint-security/secrets-manager)
- [API-Led Connectivity Whitepaper](https://www.mulesoft.com/resources/api/api-led-connectivity)
- [Secure Properties Module](https://docs.mulesoft.com/mule-runtime/latest/secure-configuration-properties)
