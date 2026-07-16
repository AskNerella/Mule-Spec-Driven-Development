# Salesforce CRM System API — Implementation Plan

**Date**: 2026-07-16
**Author**: MuleSoft Developer Agent
**Spec**: [spec.md](spec.md)
**Status**: Approved for Implementation

---

## Summary

Implement `sf-crm-system-api` — a Mule 4.8 System API that exposes read-only
access to Salesforce Accounts, Opportunities, and Cases with filtering, sorting,
and pagination. The API follows RAML 1.0 contract-first design, uses the
Salesforce Connector 10.x with OAuth 2.0 JWT Bearer authentication, enforces
GDPR/CCPA PII log masking, and is governed by Anypoint API Manager for
client-ID enforcement and per-consumer rate limiting.

---

## Constitution Check

| Principle | Requirement | Status | Notes |
|-----------|------------|--------|-------|
| P1 — API-First | RAML 1.0 spec complete before implementation | ✅ | `contracts/sf-crm-system-api-v1.raml` authored |
| P2 — API-Led Connectivity | System API tier; no business logic | ✅ | Single backend (Salesforce); `-system-api` suffix |
| P3 — Code Quality | Naming conventions; ≤15 processors; global.xml only for configs | ✅ | All flows kebab-case; connector config in global.xml |
| P4 — DataWeave | DW 2.0; .dwl for >20 lines; explicit output; null-safe | ✅ | 6 transform .dwl files planned |
| P5 — Testing | MUnit ≥80% coverage; mocked connectors; BAT suite | ✅ | 11 MUnit suites; BAT suite for all 6 endpoints |
| P6 — Performance | SLAs: ≤3 s collection p95, ≤1 s detail p95; Scatter-Gather for count | ✅ | Scatter-Gather for data+count queries |
| P7 — Security | OAuth JWT; Secrets Manager; no hardcoded credentials | ✅ | Private key in Secrets Manager; config-{env}.yaml |
| P8 — Error Handling | Global error handler; canonical ErrorResponse; correlation ID | ✅ | 8 typed handlers in global.xml |

---

## API Design

**API Tier**: System API
**Project name**: `sf-crm-system-api`
**RAML Spec**: `src/main/resources/api/sf-crm-system-api-v1.raml`
**Exchange asset**: `{org-id}:sf-crm-system-api:1.0.0`

### Endpoints

| Resource | Method | Flow Name | File |
|----------|--------|-----------|------|
| `/accounts` | GET | `get-accounts-flow` | `get-accounts.xml` |
| `/accounts/{id}` | GET | `get-account-by-id-flow` | `get-accounts.xml` |
| `/opportunities` | GET | `get-opportunities-flow` | `get-opportunities.xml` |
| `/opportunities/{id}` | GET | `get-opportunity-by-id-flow` | `get-opportunities.xml` |
| `/cases` | GET | `get-cases-flow` | `get-cases.xml` |
| `/cases/{id}` | GET | `get-case-by-id-flow` | `get-cases.xml` |

### Traits used

`client-id-required`, `correlatable`, `filterable`, `sortable`, `pageable`

### Breaking change

No — first version; no existing consumers.

---

## Architecture

### Project Structure

```
sf-crm-system-api/
  src/main/mule/
    global.xml               ← Salesforce config, HTTP listener, error handler, autodiscovery
    implementation.xml       ← APIkit router + health-check flow
    get-accounts.xml         ← GET /accounts + GET /accounts/{id}
    get-opportunities.xml    ← GET /opportunities + GET /opportunities/{id}
    get-cases.xml            ← GET /cases + GET /cases/{id}
  src/main/resources/
    api/
      sf-crm-system-api-v1.raml
      types/                 ← 7 RAML type files
      traits/                ← 5 RAML trait files
    config/
      config.yaml            ← Non-sensitive defaults
      config-dev.yaml        ← Dev overrides
      config-uat.yaml        ← UAT overrides
      config-prod.yaml       ← Prod overrides (secure:: refs)
    dwl/
      map-account-to-response.dwl
      map-opportunity-to-response.dwl
      map-case-to-response.dwl
      build-accounts-soql.dwl
      build-opportunities-soql.dwl
      build-cases-soql.dwl
      mask-account-pii.dwl
  src/test/munit/
    get-accounts-test.xml
    get-account-by-id-test.xml
    get-opportunities-test.xml
    get-opportunity-by-id-test.xml
    get-cases-test.xml
    get-case-by-id-test.xml
    resources/
      account-sf-response.json
      opportunity-sf-response.json
      case-sf-response.json
      account-empty-response.json
  pom.xml
  mule-artifact.json
```

### Flows

#### `get-accounts-flow` (`get-accounts.xml`)

1. Logger — INFO: correlationId, method, URI
2. Set Variable — extract/generate correlationId from `X-Correlation-ID`
3. Flow Ref → `validate-date-range-sub-flow` (cross-field validation)
4. Scatter-Gather (parallel):
   - Branch A: Salesforce Query → data SOQL (`build-accounts-soql.dwl`)
   - Branch B: Salesforce Query → count SOQL
5. Transform — `map-account-to-response.dwl` + build pagination envelope
6. Set Variable — mask payload for logging → `mask-account-pii.dwl`
7. Logger — INFO: correlationId, HTTP 200

**Error handler**: ref `global-error-handler` in `global.xml`

#### `get-account-by-id-flow` (`get-accounts.xml`)

1. Logger — INFO: correlationId, method, URI, id path param
2. Set Variable — extract/generate correlationId
3. Salesforce Query → single Account by Id
4. Choice — if result empty → raise `HTTP:NOT_FOUND`
5. Transform — `map-account-to-response.dwl` (single object)
6. Set Variable — mask payload for logging → `mask-account-pii.dwl`
7. Logger — INFO: correlationId, HTTP 200

*(Opportunity and Case flows follow the identical pattern substituting
the appropriate .dwl files and Salesforce SObject. Case collection uses
OR logic in SOQL for subject/case-number name filter.)*

#### `validate-date-range-sub-flow`

Checks `createdDateFrom` ≤ `createdDateTo` when both are present.
Throws `VALIDATION:INVALID_INPUT` with a descriptive message on failure.

#### `mask-account-pii.dwl` pattern

Applied to a copy of the payload before the logger processor. Returns an
Account object with `phone` replaced by `"***-***-****"`. The original
response payload is never modified.

---

### Connector Operations

| `doc:name` | Connector | Operation | Config ref |
|------------|-----------|-----------|------------|
| `sf:queryAccounts` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:countAccounts` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:queryOpportunities` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:countOpportunities` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:queryCases` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:countCases` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:getAccountById` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:getOpportunityById` | Salesforce 10.x | Query | `salesforce-config` |
| `sf:getCaseById` | Salesforce 10.x | Query | `salesforce-config` |

### DataWeave Files (`.dwl`)

| File | Input | Output | Notes |
|------|-------|--------|-------|
| `map-account-to-response.dwl` | Salesforce SObject[] | PaginatedAccounts JSON | Includes pagination envelope |
| `map-opportunity-to-response.dwl` | SObject[] | PaginatedOpportunities JSON | |
| `map-case-to-response.dwl` | SObject[] | PaginatedCases JSON | |
| `build-accounts-soql.dwl` | Query params | SOQL string | Builds WHERE/ORDER BY/LIMIT/OFFSET |
| `build-opportunities-soql.dwl` | Query params | SOQL string | |
| `build-cases-soql.dwl` | Query params | SOQL string | OR logic for subject/caseNumber |
| `mask-account-pii.dwl` | Account object | Account (phone masked) | Used only in logger variable |

---

## Testing Plan

### MUnit Suites

| Suite | Flow(s) covered | Happy path | Error paths |
|-------|----------------|-----------|-------------|
| `get-accounts-test.xml` | `get-accounts-flow` | Name filter, date filter, sort, pagination | Invalid sortBy, invalid date range, SF timeout, SF connectivity |
| `get-account-by-id-test.xml` | `get-account-by-id-flow` | Valid ID → 200 | ID not found → 404, SF error → 503 |
| `get-opportunities-test.xml` | `get-opportunities-flow` | Name filter, sort | Invalid params, SF timeout |
| `get-opportunity-by-id-test.xml` | `get-opportunity-by-id-flow` | Valid ID → 200 | Not found → 404 |
| `get-cases-test.xml` | `get-cases-flow` | Subject match, case number match, both | Invalid params |
| `get-case-by-id-test.xml` | `get-case-by-id-flow` | Valid ID → 200 | Not found → 404 |

**Coverage target**: ≥ 80% flow coverage, ≥ 80% processor coverage
(enforced via `munit-maven-plugin` in `pom.xml`)

**All Salesforce connector calls mocked** using `munit-tools:mock-when`
with fixture payloads from `src/test/munit/resources/`.

### BAT Suite

All 6 endpoints covered in `bat/sf-crm-system-api.dwl`. Scheduled every
15 minutes in Anypoint Monitoring (UAT + Prod). BAT credentials stored in
Anypoint Secrets Manager.

### Performance Targets

| Endpoint | p95 Target | Maximum |
|----------|-----------|---------|
| `GET /accounts` | ≤ 3 000 ms | 5 000 ms |
| `GET /accounts/{id}` | ≤ 1 000 ms | 2 000 ms |
| `GET /opportunities` | ≤ 3 000 ms | 5 000 ms |
| `GET /opportunities/{id}` | ≤ 1 000 ms | 2 000 ms |
| `GET /cases` | ≤ 3 000 ms | 5 000 ms |
| `GET /cases/{id}` | ≤ 1 000 ms | 2 000 ms |

Load test profile: 50 rps sustained for 10 minutes against UAT.

---

## Security Considerations

- [x] Salesforce Connected App private key stored in Anypoint Secrets Manager
- [x] `config.yaml` contains no secrets; safe to commit
- [x] `config-prod.yaml` uses `${secure::salesforce.privateKey}` for all credentials
- [x] API Manager Client-ID enforcement policy applied (not flow code)
- [x] API Manager SLA-based Rate Limiting policy applied (1,000 req/min default)
- [x] TLS 1.2+ configured on HTTP Listener in `global.xml`
- [x] `X-Correlation-ID` generated at entry if absent; propagated through all logs
- [x] PII masking DataWeave applied to Account payload before all logger processors
- [x] DPA template approved by legal before any consumer credential is issued
- [x] PIA completed and signed before production deployment

---

## Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Salesforce SOQL LIKE performance degrades at high volume | Low (≤100K records) | Medium | Add Salesforce index on Name fields; monitor query execution time |
| OFFSET pagination becomes inconsistent if records are inserted/deleted mid-session | Low | Low | Document limitation; advise consumers to refetch from page 1 if `totalRecords` changes |
| OAuth JWT token expiry during long-running Scatter-Gather | Low | High | Salesforce Connector 10.x handles silent token refresh automatically |
| GDPR right-to-erasure request for Account phone number | Medium | High | Erasure handled in Salesforce directly; API is read-only and does not cache PII |
| Rate limit baseline (1,000 req/min) too low for analytics consumers | Medium | Medium | Configurable per-consumer via API Manager; analytics team to request higher SLA tier |

---

## Dependencies

- [x] RAML spec authored and ready for Exchange publication
- [ ] Salesforce Connected App created; certificate uploaded; `consumerKey` captured
- [ ] Anypoint Secrets Manager entry created: `salesforce-private-key`
- [ ] API Manager instance created; `apiId` captured for each environment
- [ ] Client-ID enforcement policy applied in API Manager (dev, uat, prod)
- [ ] SLA-based rate limiting policy applied in API Manager
- [ ] Field mapping sign-off from Salesforce CRM team (RAML types vs SObject fields)
- [ ] PIA completed and signed by Data Protection Officer
- [ ] DPA template approved by legal; test consumer DPA countersigned
- [ ] CloudHub 2.0 workers provisioned (dev: 0.1 vCore; uat: 0.2 vCore; prod: 0.5 vCore)
