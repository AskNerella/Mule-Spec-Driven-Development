# [FEATURE_NAME] — Implementation Tasks

**Spec reference**: `.specify/specs/[spec-file].md`
**Sprint**: [SPRINT_ID]
**Assignee**: [ASSIGNEE]
**Status**: Not Started | In Progress | In Review | Done

---

## Phase 0 — Tooling & Project Scaffolding (P9 Compliance)

*Use MuleSoft MCP DX Server tools. Manual file creation is prohibited per
Principle 9 of the project constitution.*

- [ ] **Confirm DX Server available** — verify `mulesoft-dx` MCP server is connected and `create_mule_project` tool is accessible before starting any project generation.
- [ ] **Scaffold Mule project** — use `create_mule_project` (not manual `write_to_file` for `pom.xml` / `mule-artifact.json`); specify project name, path, runtime version, and JDK version.
- [ ] **Create API spec project (if applicable)** — use `create_api_spec_project` with `language`, `languageVersion`, `projectName`, and `projectPath`; do not manually create RAML/OAS directory structures.
- [ ] **Generate flows** — use `generate_mule_flow` for each flow and sub-flow; provide `projectPath`, `projectXmlPath`, and `originalUserPrompt`; do not author Mule XML by hand.
- [ ] **Implement API spec** (if applicable) — use `implement_api_spec` (mode: `local_scaffolding` or `exchange_api_scaffolding`) to generate APIkit flows from the RAML spec.

---

## Phase 1 — API Design & Specification

- [ ] **Draft RAML spec** — Create `src/main/resources/api/[api-name]-v[N].raml`
  with all resources, methods, types, traits, and examples.
- [ ] **Define error response type** — Add/verify `types/ErrorResponse.raml`
  with fields: `code`, `message`, `correlationId`, `timestamp`.
- [ ] **Define traits** — Create/update `traits/client-id-required.raml`,
  `traits/correlatable.raml`, and any pagination trait.
- [ ] **Add examples** — Populate `examples/` with at least one happy-path
  and one error example per operation.
- [ ] **RAML review** — Spec reviewed and approved by Architecture lead; zero
  RAML parser warnings.
- [ ] **Publish to Exchange** — Publish RAML spec to Anypoint Exchange before
  implementation begins; capture asset coordinates.

---

## Phase 1 — Global Configuration

- [ ] **Update `global.xml`** — Add connector config, HTTP Requester config with
  `maxConnections`, `connectionIdleTimeout`, `responseTimeout`.
- [ ] **Configure TLS context** — Add TLS context to `global.xml` for HTTPS
  endpoints (protocol: TLSv1.2+).
- [ ] **Add API Autodiscovery** — Configure `api-autodiscovery` element with
  `apiId` referencing `${api.id}` from YAML.
- [ ] **Update `config.yaml`** — Add new property keys with non-sensitive
  defaults (host, port, timeout, retry settings).
- [ ] **Update `config-<env>.yaml`** — Add environment-specific overrides;
  production values reference `${secure::...}`.
- [ ] **Create Secrets Manager entry** (if applicable) — Store credential in
  Anypoint Secrets Manager; document secret name.
- [ ] **Verify global error handler** — Confirm all required `on-error-propagate`
  handlers exist in `global.xml` for the error types declared in the spec.

---

## Phase 2 — Mule Flow Implementation

- [ ] **Create `[resource]-[verb].xml`** — Scaffold implementation file; add
  APIkit-generated flow stub referencing the global error handler.
- [ ] **Implement main flow** — Build `[verb]-[resource]-flow` per the processor
  sequence in the spec; max 15 processors.
- [ ] **Implement correlation ID handling** — Extract `X-Correlation-ID` from
  headers; generate UUID v4 if absent; store as flow variable.
- [ ] **Implement request logging** — Add INFO logger at flow entry: correlationId,
  HTTP method, URI.
- [ ] **Create `validate-[entity]-payload` sub-flow** — Implement business-rule
  validation; throw `VALIDATION:INVALID_INPUT` on failure.
- [ ] **Create connector call sub-flow** — Wrap downstream call with
  `until-successful`; configure `maxRetries` and `millisBetweenRetries` from
  YAML properties.
- [ ] **Implement Scatter-Gather** (if applicable) — Replace sequential downstream
  calls with `scatter-gather` for independent systems.
- [ ] **Implement response logging** — Add INFO logger at flow exit: correlationId,
  HTTP status code.
- [ ] **Verify `doc:name`** — All processors have descriptive `doc:name`; no
  generic defaults remain.

---

## Phase 3 — DataWeave Transformations

- [ ] **Create `dwl/[map-source-to-target].dwl`** — Implement transformation per
  spec; declare `%dw 2.0` header and explicit `output` directive.
- [ ] **Add null-safety** — All external payload field accesses use `default`,
  `?`, or `?:` operators.
- [ ] **Extract reusable functions** — Define helper functions with `fun` keyword
  in camelCase; avoid reusing inline lambdas.
- [ ] **Mask PII in loggers** — DataWeave masking function applied to sensitive
  fields before every `logger` processor that logs payload data.
- [ ] **DataWeave playground verification** — Test transformation against all
  fixture payloads in the DataWeave Playground before MUnit integration.

---

## Phase 4 — MUnit Tests

- [ ] **Scaffold MUnit suite** — Create `src/test/munit/[resource]-[verb]-test.xml`
  with `munit:config` and coverage configuration.
- [ ] **Configure coverage thresholds** — Ensure `munit-maven-plugin` in `pom.xml`
  requires ≥ 80% flow and ≥ 80% processor coverage.
- [ ] **Add fixture payloads** — Place JSON/XML fixtures in
  `src/test/munit/resources/`.
- [ ] **Implement happy-path test** — Mock all connectors with
  `munit-tools:mock-when`; assert response status and body using
  `munit-tools:assert-that` with descriptive messages.
- [ ] **Implement not-found / empty-result test** — Mock connector to return
  empty; assert `404` ErrorResponse.
- [ ] **Implement timeout test** — Mock HTTP requester to throw `HTTP:TIMEOUT`;
  assert `504` ErrorResponse.
- [ ] **Implement invalid input test** — Send payload missing required field;
  assert `400` ErrorResponse.
- [ ] **Run `mvn test`** — All tests pass; coverage thresholds met; no live
  connector calls made.

---

## Phase 5 — Performance & Observability

- [ ] **Declare streaming strategy** (if payload > 1 000 records) — Add
  repeatable file-store streaming to HTTP Listener.
- [ ] **Configure `ee:cache` scope** (if applicable) — Set TTL from YAML;
  cache key derived from stable request attributes.
- [ ] **Add custom Anypoint Monitoring metrics** — Emit success rate, error rate,
  and p95 per endpoint.
- [ ] **Configure Anypoint Monitoring alerts** — Error rate > 1% warning,
  > 5% critical on 5-minute rolling window.
- [ ] **Expose health check endpoint** — `GET /api/v[N]/health` returns `200 OK`
  with `{"status": "UP"}`.
- [ ] **Run load test in UAT** — Execute agreed load profile; attach results to
  release ticket; confirm p95 ≤ target SLA.

---

## Phase 6 — BAT & Post-Deploy Validation

- [ ] **Update BAT suite** (if applicable) — Add happy-path test case to
  `bat/[api-name].dwl`; credentials sourced from Secrets Manager.
- [ ] **Deploy to UAT** — Deploy application; verify API Autodiscovery in API
  Manager shows API as active.
- [ ] **Run BAT suite in UAT** — All tests pass in Anypoint Monitoring Functional
  Monitoring; schedule set to every 15 minutes.
- [ ] **Smoke test with real consumer** — Verify Experience/Process API returns
  expected payload via a real API call from a test consumer app.

---

## Phase 7 — Documentation (P10 Compliance)

*Create and populate the `docs/` folder before the release review.*

- [ ] **Create `docs/AllEvents.md`** — Write MermaidJS sequence diagrams for
  every flow in the application showing consumer → API → downstream system
  → response paths, including error paths.
- [ ] **Create `docs/PRD.md`** — Document business context, user personas,
  functional and non-functional requirements, out-of-scope items.
- [ ] **Create `docs/TDD.md`** — Document architecture overview, system
  connections, data model / entity mappings, authentication design, error
  strategy, deployment architecture.
- [ ] **Create `docs/Mapping.xlsx`** — Spreadsheet with columns: Source Field,
  Source Type, Target Field, Target Type, Transformation Rule, DWL File,
  Notes. One row per mapped field across all transformations.

---

## Phase 8 — Review & Release

- [ ] **Pull request — constitution compliance checklist** — All 8 principles
  verified in PR description; no checklist items unchecked.
- [ ] **Code review — naming conventions** — All flow names, sub-flow names,
  `doc:name` values, and DataWeave identifiers follow spec conventions.
- [ ] **Code review — security** — No plaintext secrets; `config.yaml` safe to
  commit; secure properties and Secrets Manager used correctly.
- [ ] **Code review — error handling** — Global error handler covers all declared
  error types; canonical `ErrorResponse` returned in all error paths.
- [ ] **Merge approval** — Two approvals obtained (Architecture lead + QA lead).
- [ ] **Tag release** — Git tag created following SemVer; release notes reference
  RAML spec version and Exchange asset coordinates.
- [ ] **Notify consumers** — Any breaking RAML changes communicated to consuming
  teams with migration guide and transition timeline.
