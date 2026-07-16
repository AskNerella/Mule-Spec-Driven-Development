# Salesforce CRM System API — Implementation Tasks

**Spec reference**: [spec.md](spec.md)
**Plan reference**: [plan.md](plan.md)
**Sprint**: TBD
**Assignee**: TBD
**Status**: Not Started

---

## User Story Map

| Story | FRs covered | Goal |
|-------|------------|------|
| US1 | FR-01, FR-02 | Account collection and detail endpoints |
| US2 | FR-03, FR-04 | Opportunity collection and detail endpoints |
| US3 | FR-05, FR-06 | Case collection and detail endpoints (OR filter) |
| US4 | FR-11, FR-12, SC-1 | Governance: rate limiting, PII compliance, monitoring, availability |

*FR-07 (validation), FR-08 (errors), FR-09 (auth), FR-10 (correlation ID)
are cross-cutting and implemented in Phase 2 (Foundational) before any story.*

---

## Phase 1 — Project Setup

*Initialize the Mule 4.8 Maven project and copy design artifacts into the
Mule source tree. No stories depend on incomplete tasks below — all must
finish before Phase 2.*

- [ ] T001 Create Mule 4.8 Maven project `sf-crm-system-api` with `pom.xml` including pinned dependency versions from `research.md`: Salesforce Connector 10.18.0, HTTP Connector 1.10.4, APIkit 1.9.3, Secure Properties 1.2.7, MUnit Runner 3.1.0, MUnit Tools 3.1.0 — file: `pom.xml`
- [ ] T002 Create `mule-artifact.json` with `minMuleVersion: 4.8.0` and declare all connector classloaders — file: `mule-artifact.json`
- [ ] T003 [P] Copy RAML root and all type/trait files from `specs/001-sf-crm-data-api/contracts/` into `src/main/resources/api/` preserving the `types/` and `traits/` subdirectory structure — file: `src/main/resources/api/sf-crm-system-api-v1.raml`
- [ ] T004 [P] Create `src/main/resources/config/config.yaml` with non-sensitive defaults: `http.port: "8081"`, `salesforce.apiVersion: "59.0"`, `retry.maxAttempts: "3"`, `retry.backoffMs: "1000"`, `salesforce.responseTimeoutMs: "5000"`, `api.id: "REPLACE_WITH_APIM_INSTANCE_ID"` — file: `src/main/resources/config/config.yaml`
- [ ] T005 [P] Create `src/main/resources/config/config-dev.yaml` with dev Salesforce host and `api.id` placeholder — file: `src/main/resources/config/config-dev.yaml`
- [ ] T006 [P] Create `src/main/resources/config/config-uat.yaml` with UAT Salesforce host — file: `src/main/resources/config/config-uat.yaml`
- [ ] T007 [P] Create `src/main/resources/config/config-prod.yaml` with all credentials as `${secure::...}` references (e.g., `${secure::salesforce.consumerKey}`, `${secure::salesforce.privateKey}`) — file: `src/main/resources/config/config-prod.yaml`

---

## Phase 2 — Foundational (Blocks all User Stories)

*Complete these before starting any user story phase. These establish the
globally shared infrastructure that every flow depends on.*

- [ ] T008 Configure `sf:config` (Salesforce Connector OAuth 2.0 JWT Bearer) in `src/main/mule/global.xml` referencing `${salesforce.consumerKey}`, `${salesforce.username}`, `${secure::salesforce.privateKey}`, and `${salesforce.apiVersion}` — file: `src/main/mule/global.xml`
- [ ] T009 Configure `http:listener-config` in `src/main/mule/global.xml` with `host: "0.0.0.0"`, `port: "${http.port}"`, and TLS context (`TLSv1.2` minimum) — file: `src/main/mule/global.xml`
- [ ] T010 Configure `secure-properties:config` in `src/main/mule/global.xml` with AES-256-CBC algorithm; encryption key injected via `-Dmule.encryptionKey` runtime property — file: `src/main/mule/global.xml`
- [ ] T011 Configure `api-gateway:autodiscovery` in `src/main/mule/global.xml` referencing `apiId: "${api.id}"` and `flowRef: "sf-crm-system-api-v1-main"` — file: `src/main/mule/global.xml`
- [ ] T012 Implement global error handler `global-error-handler` in `src/main/mule/global.xml` with typed `on-error-propagate` handlers: `SALESFORCE:CONNECTIVITY` → 503, `SALESFORCE:TIMEOUT` → 504, `SALESFORCE:INVALID_SESSION` → 503, `SALESFORCE:QUERY_ERROR` → 500, `APIKIT:BAD_REQUEST` → 400, `VALIDATION:INVALID_INPUT` → 422, `HTTP:NOT_FOUND` → 404, `ANY` → 500; each handler sets a canonical `ErrorResponse` JSON body using DataWeave with `correlationId` from flow variable — file: `src/main/mule/global.xml`
- [ ] T013 Generate APIkit flows from `sf-crm-system-api-v1.raml` into `src/main/mule/implementation.xml`; APIkit router flow named `sf-crm-system-api-v1-main`; error handler references `global-error-handler` — file: `src/main/mule/implementation.xml`
- [ ] T014 Implement health-check flow `get-health-flow` in `src/main/mule/implementation.xml`: `GET /health` → set payload `{"status":"UP"}` → HTTP 200 — file: `src/main/mule/implementation.xml`
- [ ] T015 Implement sub-flow `set-correlation-id-sub-flow` in `src/main/mule/implementation.xml`: extract `X-Correlation-ID` request header; if null generate UUID v4 via `uuid()`; store in flow variable `correlationId` — file: `src/main/mule/implementation.xml`
- [ ] T016 Implement sub-flow `validate-date-range-sub-flow` in `src/main/mule/implementation.xml`: if `attributes.queryParams.createdDateFrom` and `createdDateTo` both present and `createdDateFrom > createdDateTo`, throw `VALIDATION:INVALID_INPUT` with message "createdDateFrom must be earlier than or equal to createdDateTo" — file: `src/main/mule/implementation.xml`
- [ ] T017 Create `src/main/resources/dwl/mask-account-pii.dwl`: DataWeave 2.0 function `fun maskPhone(phone)` returning `"***-***-****"` when non-null; output transforms an Account object replacing `phone` with masked value; `%dw 2.0`, `output application/json` — file: `src/main/resources/dwl/mask-account-pii.dwl`
- [ ] T018 Add `munit-maven-plugin` to `pom.xml` test build with coverage thresholds: `flowCoverageRequiredPercentage: 80`, `processorCoverageRequiredPercentage: 80`; build MUST fail below threshold — file: `pom.xml`

---

## Phase 3 — US1: Account Endpoints

**Story goal**: `GET /accounts` (filterable, sortable, paginated) and
`GET /accounts/{id}` both return correct Account data from Salesforce.

**Independent test criteria**:
- `GET /accounts?name=Acme` returns only Accounts whose name contains "Acme"
- `GET /accounts?createdDateFrom=2026-01-01&createdDateTo=2026-06-30` returns
  only records in date range
- `GET /accounts?sortBy=name&sortOrder=asc` returns alphabetically sorted records
- `GET /accounts/{id}` returns 200 with full Account; invalid ID returns 404
- `mvn test` passes with ≥ 80% coverage on Account flows

- [ ] T019 [US1] Create `src/main/resources/dwl/build-accounts-soql.dwl`: DataWeave 2.0 (`%dw 2.0`, `output text/plain`) that builds Account SOQL SELECT with dynamic WHERE (name LIKE, CreatedDate range), ORDER BY (Name or CreatedDate, asc/desc), LIMIT, OFFSET from flow variables; null-safe operators required — file: `src/main/resources/dwl/build-accounts-soql.dwl`
- [ ] T020 [US1] Create `src/main/resources/dwl/map-account-to-response.dwl`: DataWeave 2.0 (`output application/json`) that maps Salesforce SObject array to PaginatedAccounts JSON envelope (`data` + `pagination`); maps SF field names to API field names per `data-model.md`; null-safe `default` on all nullable fields — file: `src/main/resources/dwl/map-account-to-response.dwl`
- [ ] T021 [US1] Implement `get-accounts-flow` in `src/main/mule/get-accounts.xml` (max 7 processors): Logger (INFO) → Flow Ref `set-correlation-id-sub-flow` → Flow Ref `validate-date-range-sub-flow` → Scatter-Gather (Branch A: `sf:queryAccounts` with data SOQL; Branch B: `sf:countAccounts` with count SOQL) → Transform using `map-account-to-response.dwl` + build pagination envelope → Set Variable maskLogPayload (`mask-account-pii.dwl`) → Logger (INFO, masked) — error handler ref: `global-error-handler` — file: `src/main/mule/get-accounts.xml`
- [ ] T022 [US1] Implement `get-account-by-id-flow` in `src/main/mule/get-accounts.xml` (max 7 processors): Logger (INFO) → Flow Ref `set-correlation-id-sub-flow` → `sf:getAccountById` query (single record by Id) → Choice: if empty result → raise `HTTP:NOT_FOUND` → Transform using `map-account-to-response.dwl` (single) → Set Variable maskLogPayload → Logger (INFO, masked) — file: `src/main/mule/get-accounts.xml`
- [ ] T023 [P] [US1] Create MUnit suite `src/test/munit/get-accounts-test.xml` with mocked `sf:queryAccounts` and `sf:countAccounts`; fixture: `src/test/munit/resources/account-sf-response.json`; test cases: (a) name filter returns matching records only, (b) date range filter returns in-range records, (c) sort by name asc, (d) invalid sortBy → 400, (e) date range inversion → 400, (f) SF timeout → 504, (g) SF connectivity error → 503 — file: `src/test/munit/get-accounts-test.xml`
- [ ] T024 [P] [US1] Create MUnit suite `src/test/munit/get-account-by-id-test.xml` with mocked `sf:getAccountById`; fixture: `account-sf-response.json`; test cases: (a) valid ID → 200 full Account with all fields, (b) ID not found (empty SF result) → 404 ErrorResponse, (c) SF error → 503 ErrorResponse; assert `phone` NOT present unmasked in any log variable — file: `src/test/munit/get-account-by-id-test.xml`

---

## Phase 4 — US2: Opportunity Endpoints

**Story goal**: `GET /opportunities` (filterable, sortable, paginated) and
`GET /opportunities/{id}` return correct Opportunity data from Salesforce.

**Independent test criteria**:
- `GET /opportunities?name=Renewal` returns only matching Opportunities
- `GET /opportunities?sortBy=createdDate&sortOrder=desc` returns newest first
- `GET /opportunities/{id}` returns 200; invalid ID returns 404
- `mvn test` passes with ≥ 80% coverage on Opportunity flows

- [ ] T025 [P] [US2] Create `src/main/resources/dwl/build-opportunities-soql.dwl`: same pattern as `build-accounts-soql.dwl` but for Opportunity SObject (fields: Id, Name, StageName, Amount, CloseDate, AccountId, CreatedDate, LastModifiedDate); null-safe operators — file: `src/main/resources/dwl/build-opportunities-soql.dwl`
- [ ] T026 [P] [US2] Create `src/main/resources/dwl/map-opportunity-to-response.dwl`: maps Opportunity SObject array to PaginatedOpportunities JSON; maps `StageName` → `stageName`, `CloseDate` → `closeDate`, `AccountId` → `accountId`; `Amount` null-safe `default null`; `%dw 2.0`, `output application/json` — file: `src/main/resources/dwl/map-opportunity-to-response.dwl`
- [ ] T027 [US2] Implement `get-opportunities-flow` in `src/main/mule/get-opportunities.xml` (same 7-processor Scatter-Gather pattern as `get-accounts-flow`, substituting `sf:queryOpportunities`, `sf:countOpportunities`, and `map-opportunity-to-response.dwl`; no PII masking required for Opportunity) — file: `src/main/mule/get-opportunities.xml`
- [ ] T028 [US2] Implement `get-opportunity-by-id-flow` in `src/main/mule/get-opportunities.xml` (same pattern as `get-account-by-id-flow` substituting `sf:getOpportunityById`) — file: `src/main/mule/get-opportunities.xml`
- [ ] T029 [P] [US2] Create MUnit suite `src/test/munit/get-opportunities-test.xml`; mocked `sf:queryOpportunities`, `sf:countOpportunities`; fixture: `src/test/munit/resources/opportunity-sf-response.json`; test cases: (a) name filter, (b) date range, (c) sort, (d) invalid params → 400, (e) SF timeout → 504 — file: `src/test/munit/get-opportunities-test.xml`
- [ ] T030 [P] [US2] Create MUnit suite `src/test/munit/get-opportunity-by-id-test.xml`; mocked `sf:getOpportunityById`; test cases: (a) valid ID → 200, (b) not found → 404, (c) SF error → 503 — file: `src/test/munit/get-opportunity-by-id-test.xml`

---

## Phase 5 — US3: Case Endpoints

**Story goal**: `GET /cases` (with OR logic: name filter matches subject OR
case number) and `GET /cases/{id}` return correct Case data from Salesforce.

**Independent test criteria**:
- `GET /cases?name=00001` returns cases where `caseNumber` OR `subject` contains "00001"
- `GET /cases?name=login` returns cases where `subject` contains "login"
- `GET /cases/{id}` returns 200; invalid ID returns 404
- `mvn test` passes with ≥ 80% coverage on Case flows

- [ ] T031 [P] [US3] Create `src/main/resources/dwl/build-cases-soql.dwl`: same pattern as `build-accounts-soql.dwl` but for Case SObject; name filter generates `(Subject LIKE '%:name%' OR CaseNumber LIKE '%:name%')` using OR logic; sort field for `sortBy=name` resolves to `Subject`; `%dw 2.0`, `output text/plain` — file: `src/main/resources/dwl/build-cases-soql.dwl`
- [ ] T032 [P] [US3] Create `src/main/resources/dwl/map-case-to-response.dwl`: maps Case SObject array to PaginatedCases JSON; maps `CaseNumber` → `caseNumber`, `Subject` → `subject`, `AccountId` → `accountId`, `ContactId` → `contactId`; all nullable fields use `default null`; `%dw 2.0`, `output application/json` — file: `src/main/resources/dwl/map-case-to-response.dwl`
- [ ] T033 [US3] Implement `get-cases-flow` in `src/main/mule/get-cases.xml` (same 7-processor Scatter-Gather pattern; substituting `sf:queryCases`, `sf:countCases`, and `map-case-to-response.dwl`; no PII masking required for Case) — file: `src/main/mule/get-cases.xml`
- [ ] T034 [US3] Implement `get-case-by-id-flow` in `src/main/mule/get-cases.xml` (same pattern as `get-account-by-id-flow` substituting `sf:getCaseById`) — file: `src/main/mule/get-cases.xml`
- [ ] T035 [P] [US3] Create MUnit suite `src/test/munit/get-cases-test.xml`; mocked `sf:queryCases`, `sf:countCases`; fixture: `src/test/munit/resources/case-sf-response.json`; test cases: (a) name filter matches subject, (b) name filter matches case number, (c) both subject and case number match (OR), (d) date range filter, (e) invalid params → 400 — file: `src/test/munit/get-cases-test.xml`
- [ ] T036 [P] [US3] Create MUnit suite `src/test/munit/get-case-by-id-test.xml`; mocked `sf:getCaseById`; test cases: (a) valid ID → 200, (b) not found → 404, (c) SF error → 503 — file: `src/test/munit/get-case-by-id-test.xml`

---

## Phase 6 — US4: Governance, Compliance & Monitoring

**Story goal**: All API governance controls enforced (rate limiting, GDPR
compliance), Anypoint Monitoring alerts configured, 99.9% uptime SLA
instrumented, and BAT suite deployed.

**Independent test criteria** (quickstart.md Scenarios 12–15):
- Consumer exceeding quota receives `429` with `Retry-After` header
- Account `phone` value never appears unmasked in Anypoint Monitoring logs
- All 6 endpoints green in BAT Functional Monitoring
- Load test at 50 rps × 10 min shows p95 ≤ 3 s for collections, ≤ 1 s for detail

- [ ] T037 [US4] Create Anypoint API Manager instance for `sf-crm-system-api v1`; capture `apiId` for each environment (dev, uat, prod); update `config-<env>.yaml` files with actual `api.id` values — file: `src/main/resources/config/config-dev.yaml`
- [ ] T038 [US4] Apply **Client-ID Enforcement** policy to the API Manager instance (dev, uat, prod); verify that a request without `client_id`/`client_secret` headers returns `401` — no flow code changes required
- [ ] T039 [US4] Apply **SLA-Based Rate Limiting** policy to the API Manager instance; configure default SLA tier at 1,000 requests/minute per consumer; verify `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset` headers present in responses — no flow code changes required
- [ ] T040 [P] [US4] Configure **custom Anypoint Monitoring metrics** for the application: success rate, error rate, and p95 response time per endpoint; enable structured JSON logging — file: `src/main/mule/global.xml` (add `<monitoring:custom-metric>` elements or equivalent Mule 4.8 observability config)
- [ ] T041 [P] [US4] Configure **Anypoint Monitoring alerts**: error rate > 1% (WARNING) and > 5% (CRITICAL) on a 5-minute rolling window for each of the 6 endpoints — configured in Anypoint Monitoring UI; document alert names in `plan.md` Dependencies section
- [ ] T042 [P] [US4] Create BAT test suite `bat/sf-crm-system-api.dwl` covering all 6 endpoint happy-path scenarios from `quickstart.md` (Scenarios 3, 7, 10, 11 equivalents); credentials loaded from Anypoint Secrets Manager — file: `bat/sf-crm-system-api.dwl`
- [ ] T043 [US4] Deploy BAT suite to **Anypoint Functional Monitoring**; set schedule to every 15 minutes for UAT and production environments; verify all tests pass on first scheduled run
- [ ] T044 [P] [US4] Run **load test** (50 rps sustained for 10 minutes) against UAT environment using a tool of choice (e.g., Apache JMeter, Gatling); attach results report to release ticket; verify p95 ≤ 3,000 ms for collection endpoints and ≤ 1,000 ms for detail endpoints per `plan.md` performance targets
- [ ] T045 [P] [US4] Obtain **Privacy Impact Assessment (PIA)** sign-off from Data Protection Officer before production deployment; file signed PIA in the project's compliance folder
- [ ] T046 [P] [US4] Confirm all test consumers have a countersigned **Data Processing Agreement (DPA)** on file in the API Manager consumer registry before production credentials are issued

---

## Phase 7 — Polish & Release

*Cross-cutting review tasks that apply to the entire implementation. Run
after all user-story phases are complete.*

- [ ] T047 Run `mvn test` and confirm total flow coverage ≥ 80% and processor coverage ≥ 80% across all suites; fix any failing assertions before proceeding — file: all MUnit suites
- [ ] T048 [P] Code review checklist: verify every flow name is kebab-case; every processor has a descriptive `doc:name`; no flow exceeds 15 processors; no connector config exists outside `global.xml` — file: `src/main/mule/*.xml`
- [ ] T049 [P] Code review checklist: verify all DataWeave scripts have `%dw 2.0` header and explicit `output` directive; every external payload access uses null-safe operators (`default`, `?`); no DataWeave makes HTTP calls or side effects — file: `src/main/resources/dwl/*.dwl`
- [ ] T050 [P] Code review checklist: verify `config.yaml` contains no secrets; `config-prod.yaml` uses only `${secure::...}` references; no plaintext credential in any committed file — run `grep -r "password\|secret\|privateKey" src/main/resources/config/config.yaml` and confirm no matches
- [ ] T051 Publish **RAML spec to Anypoint Exchange** as `sf-crm-system-api:1.0.0`; confirm spec is discoverable and all examples render correctly in Exchange API console
- [ ] T052 Tag Git release `v1.0.0`; write release notes referencing Exchange asset coordinates `{org-id}:sf-crm-system-api:1.0.0` and RAML version `v1`; notify consuming teams

---

## Dependency Graph

```
Phase 1 (T001–T007)
    ↓
Phase 2 (T008–T018)
    ↓
┌──────────────┬──────────────┬──────────────┐
│   Phase 3    │   Phase 4    │   Phase 5    │
│  US1 Accts   │  US2 Opps    │  US3 Cases   │  ← Run in parallel
│ T019–T024    │  T025–T030   │  T031–T036   │
└──────────────┴──────────────┴──────────────┘
                    ↓
              Phase 6 (US4)
              T037–T046
                    ↓
              Phase 7 (Polish)
              T047–T052
```

**Phases 3, 4, and 5 are independent** — they can be worked on simultaneously
by different developers because they touch different Mule XML files and
different DataWeave files.

---

## Parallel Execution Examples

**Sprint 1 (Developer A)**: T001 → T002 → T008 → T009 → T010 → T011 → T012 → T013 → T014 → T015 → T016 → T017 → T018
*(Foundation — unblocks everyone else)*

**Sprint 2 (Developer A)**: T019 → T020 → T021 → T022 → T023 → T024
*(US1: Account endpoints)*

**Sprint 2 (Developer B, parallel)**: T025 → T026 → T027 → T028 → T029 → T030
*(US2: Opportunity endpoints)*

**Sprint 2 (Developer C, parallel)**: T031 → T032 → T033 → T034 → T035 → T036
*(US3: Case endpoints)*

**Sprint 3**: T037 → T038 → T039 → T040 → T041 → T042 → T043 → T044 → T045 → T046
*(US4: Governance, compliance, monitoring)*

**Sprint 3 tail**: T047 → T048 → T049 → T050 → T051 → T052
*(Polish & release)*

---

## MVP Scope

Deliver **Phase 1 + Phase 2 + Phase 3** (T001–T024) as the Minimum Viable
Product:

- Working `GET /accounts` and `GET /accounts/{id}` with full filtering,
  sorting, pagination, PII masking, error handling, and correlation ID
- MUnit coverage ≥ 80% on Account flows
- Health check endpoint operational
- Global error handler and shared sub-flows in place (reused by US2/US3)

This gives stakeholders a testable, end-to-end Account API slice while
Opportunity and Case endpoints are completed in parallel.

---

## Implementation Strategy

1. **RAML-first**: RAML spec already authored in `contracts/`. Copy to Mule
   project and generate APIkit flows before writing any implementation logic.
2. **Global.xml first**: Complete T008–T012 before any flow implementation.
   Every flow depends on the Salesforce config and global error handler.
3. **DataWeave before flows**: Author `.dwl` files (T019–T020, T025–T026,
   T031–T032) and validate them in the DataWeave Playground before wiring
   them into flows. Isolated DW testing eliminates the most common
   transformation bugs.
4. **Mock-first testing**: Write MUnit suites (T023–T024 etc.) immediately
   after implementing each flow — never commit an untested flow.
5. **Governance last**: API Manager policies (T037–T039) are applied after the
   application is deployed to each environment; they require no code changes.
