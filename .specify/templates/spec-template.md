# [FEATURE_NAME] — Feature Specification

**Spec Version**: [SPEC_VERSION]
**Date**: [DATE]
**Author**: [AUTHOR]
**Plan reference**: `.specify/plans/[plan-file].md`
**Status**: Draft | Under Review | Approved | Implemented

---

## Overview

[Two-to-three sentence description of the feature, its business purpose, and
which API tier(s) it spans.]

---

## Constitution Compliance

This specification has been reviewed against the project constitution
(`.specify/memory/constitution.md` v1.0.0). All principles listed below MUST
be met for this specification to be approved.

| Principle | Requirement | Compliant? | Notes |
|-----------|------------|-----------|-------|
| P1 — API-First | RAML spec exists and is reviewed before implementation | [ ] | |
| P2 — API-Led Connectivity | Correct tier identified; HTTP-only cross-tier calls | [ ] | |
| P3 — Code Quality | Naming conventions, 15-processor limit, global.xml config only | [ ] | |
| P4 — DataWeave | DW 2.0 only; .dwl files for >20 lines; explicit output directive | [ ] | |
| P5 — Testing | 80% MUnit coverage; mocked connectors; BAT suite if applicable | [ ] | |
| P6 — Performance | SLAs defined; timeouts set; Scatter-Gather for parallel calls | [ ] | |
| P7 — Security | No hardcoded secrets; Secrets Manager / secure-properties used | [ ] | |
| P8 — Error Handling | Global error handler; canonical error schema; correlation ID | [ ] | |

---

## RAML API Specification

**Spec file**: `src/main/resources/api/[api-name]-v[N].raml`
**Exchange asset**: `[group-id]:[asset-id]:[version]`

### Resource Definitions

#### `[/resource-path]`

```raml
/[resource-path]:
  description: [Resource description]
  get:
    description: [Operation description]
    is: [client-id-required, pageable]
    queryParameters:
      [paramName]:
        type: string
        required: false
        description: [param description]
    responses:
      200:
        body:
          application/json:
            type: [TypeName]
            example: !include examples/[resource]-get-200.json
      400:
        body:
          application/json:
            type: ErrorResponse
      401:
        body:
          application/json:
            type: ErrorResponse
      500:
        body:
          application/json:
            type: ErrorResponse
```

### Data Types

```raml
# types/[TypeName].raml
[TypeName]:
  type: object
  properties:
    [fieldName]:
      type: string
      required: true
      description: [field description]
```

### Traits

```raml
# traits/[trait-name].raml
[traitName]:
  headers:
    X-Correlation-ID:
      type: string
      required: false
      description: Client-supplied correlation identifier
  responses:
    400:
      body:
        application/json:
          type: ErrorResponse
```

### Canonical Error Response Type

```raml
# types/ErrorResponse.raml
ErrorResponse:
  type: object
  properties:
    code:
      type: string
      required: true
    message:
      type: string
      required: true
    correlationId:
      type: string
      required: true
    timestamp:
      type: datetime
      required: true
```

---

## Mule Flow Specifications

### Flow: `[verb]-[resource]-flow`

**File**: `src/main/mule/[resource]-[verb].xml`
**Trigger**: HTTP Listener (via APIkit Router) — `[METHOD] /api/v[N]/[resource]`
**Error handler**: Global error handler (defined in `global.xml`)

**Processor sequence** (max 15 processors):

1. `[Logger]` — Log incoming request at INFO: correlationId, method, URI
2. `[Set Variable]` — Extract and store `correlationId` from `X-Correlation-ID`
   header (generate UUID if absent)
3. `[Validate]` — APIkit validates request against RAML schema
4. `[Flow Ref]` — `validate-[entity]-payload` sub-flow
5. `[Flow Ref]` — `[system]:get[Entity]` connector call sub-flow
6. `[Transform Message]` — Map response using `dwl/[map-x-to-y].dwl`
7. `[Logger]` — Log response at INFO: correlationId, HTTP status

**Sub-flow: `validate-[entity]-payload`**

Validates business rules not expressible in RAML schema (e.g., cross-field
validation, date range checks). Throws `VALIDATION:INVALID_INPUT` on failure.

**Sub-flow: `call-[system]-[action]-sub-flow`**

Calls the downstream system/tier. Implements retry via `until-successful`
(`maxRetries: ${retry.maxAttempts}`, `millisBetweenRetries: ${retry.backoffMs}`).

---

## DataWeave Specifications

### `dwl/[map-source-to-target].dwl`

**Input**: `application/json` — `[SourceType]`
**Output**: `application/json` — `[TargetType]`

```dataweave
%dw 2.0
output application/json

fun formatDate(d: String): String =
  d as Date {format: "yyyy-MM-dd"} as String {format: "MM/dd/yyyy"}

---
{
  id: payload.sourceId default "",
  name: payload.sourceName default "",
  createdDate: formatDate(payload.created) if payload.created != null else null
}
```

---

## Error Handling Specification

**Global error handler** (defined in `global.xml`, referenced by all flows):

| Error Type | Handler | HTTP Status | Response Body |
|-----------|---------|-------------|---------------|
| `HTTP:CONNECTIVITY` | on-error-propagate | 503 | ErrorResponse (`SERVICE_UNAVAILABLE`) |
| `HTTP:TIMEOUT` | on-error-propagate | 504 | ErrorResponse (`GATEWAY_TIMEOUT`) |
| `HTTP:UNAUTHORIZED` | on-error-propagate | 401 | ErrorResponse (`UNAUTHORIZED`) |
| `HTTP:NOT_FOUND` | on-error-propagate | 404 | ErrorResponse (`NOT_FOUND`) |
| `APIKIT:BAD_REQUEST` | on-error-propagate | 400 | ErrorResponse (`BAD_REQUEST`) |
| `VALIDATION:INVALID_INPUT` | on-error-propagate | 422 | ErrorResponse (`UNPROCESSABLE_ENTITY`) |
| `ANY` | on-error-propagate | 500 | ErrorResponse (`INTERNAL_SERVER_ERROR`) |

---

## Configuration Specification

### `config.yaml` additions

```yaml
http:
  port: "8081"

retry:
  maxAttempts: "3"
  backoffMs: "1000"

[system]:
  host: "[default-host]"
  port: "443"
  basePath: "/api/v1"
  responseTimeoutMs: "5000"
```

### `config-prod.yaml` additions

```yaml
[system]:
  host: "${secure::[system].host}"
  responseTimeoutMs: "3000"
```

---

## Testing Specification

### MUnit Suite: `[resource]-[verb]-test.xml`

**Coverage target**: ≥ 80% flow coverage, ≥ 80% processor coverage

| Test Case | Input | Mock | Expected Output | Expected Status |
|-----------|-------|------|-----------------|-----------------|
| Happy path | Valid `[entity]` payload | `[system]` connector mock → fixture `success-response.json` | Mapped `[TargetType]` JSON | 200 |
| Not found | Valid ID, no record | `[system]` connector mock → empty result | ErrorResponse (`NOT_FOUND`) | 404 |
| Upstream timeout | Valid payload | HTTP mock → timeout | ErrorResponse (`GATEWAY_TIMEOUT`) | 504 |
| Invalid input | Missing required field | N/A — APIkit validation | ErrorResponse (`BAD_REQUEST`) | 400 |

**Fixture files** (in `src/test/munit/resources/`):
- `[resource]-success-response.json`
- `[resource]-empty-response.json`

### BAT Suite update required: Yes / No

If Yes — add test case to `bat/[api-name].dwl` covering the new operation.

---

## Performance Requirements

| Endpoint | p95 Target | Maximum | Streaming Required | Cache TTL |
|----------|-----------|---------|-------------------|-----------|
| `[METHOD] /api/v[N]/[resource]` | ≤ [Xms] | ≤ [Yms] | No / Yes | N/A / [N]s |

Load test scenario: [brief description of load profile, e.g., 100 rps sustained
for 10 minutes against UAT environment].

---

## Security Requirements

- [ ] `config-prod.yaml` references only `${secure::...}` for credentials
- [ ] Anypoint Secrets Manager entry created: `[secret-name]`
- [ ] API Manager client-id enforcement policy applied to the API instance
- [ ] `X-Correlation-ID` header generated at entry point if absent
- [ ] PII fields masked in logger: [list fields, e.g., `email`, `phoneNumber`]

---

## Acceptance Criteria

- [ ] RAML spec published to Anypoint Exchange at version `[N.N.N]`
- [ ] All flows pass `mvn test` with ≥ 80% coverage
- [ ] p95 response time ≤ [X] ms under [Y] rps load in UAT
- [ ] Zero plaintext secrets in any committed file
- [ ] Global error handler returns canonical `ErrorResponse` for all error types
- [ ] BAT suite runs green in UAT Functional Monitoring
- [ ] API Autodiscovery configured; API visible in API Manager

---

## Open Questions

1. [Question requiring stakeholder resolution before implementation]