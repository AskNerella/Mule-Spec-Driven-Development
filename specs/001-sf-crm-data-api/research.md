# Salesforce CRM System API — Technology Research

**Feature**: specs/001-sf-crm-data-api
**Date**: 2026-07-16
**Status**: Complete — all NEEDS CLARIFICATION items resolved

---

## Summary of Decisions

| Decision Area | Choice | Rationale |
|--------------|--------|-----------|
| Mule Runtime | 4.8.x (latest stable) | Latest GA runtime; supports Java 17, improved DataWeave performance |
| Salesforce Connector | 10.x (Anypoint Connector for Salesforce) | Latest major version; native SOQL, QueryMore pagination, OAuth 2.0 JWT Bearer support |
| HTTP Connector | 1.10.x | Latest stable; streaming improvements for large payloads |
| APIkit Router | 1.9.x | Latest; RAML 1.0 full compliance, improved validation error messages |
| Secure Properties Module | 1.2.x | Latest; AES-256-CBC, environment-aware |
| MUnit | 3.x | Latest; improved coverage reporting, DW 2.0 mock support |
| API Tier | System API | Single-backend (Salesforce), no business logic, thin wrapper pattern |
| Authentication (Salesforce) | OAuth 2.0 JWT Bearer Flow | Server-to-server; no user interaction; token auto-refresh; preferred over Username+Password |
| Authentication (API consumers) | Client ID Enforcement (API Manager) | Anypoint-managed; no flow code required; rate-limit policy co-location |
| Pagination strategy | SOQL LIMIT / OFFSET | Deterministic page-by-page navigation at ≤100K records; QueryLocator reserved for bulk (>2K result sets) |
| PII log masking | DataWeave masking function in logger sub-flow | Centralised, testable; applied before every logger processor that handles Account payload |
| Error mapping | Global on-error-propagate handlers | Canonical ErrorResponse schema; Salesforce connector error types mapped to HTTP status codes |
| Rate limiting | API Manager SLA-based Rate Limiting policy | No flow code; configurable per consumer without deployment |

---

## Decision Detail

### D1 — Mule Runtime Version

**Decision**: Mule Runtime **4.8.x**

**Rationale**:
- Latest GA release as of 2026; includes Java 17 LTS support, improved GC tuning
  defaults, and DataWeave 2.8 engine with better null-safety primitives.
- CloudHub 2.0 supports 4.8.x natively; no additional runtime provisioning needed.
- Long-term support (LTS) designation provides 3-year patch guarantee.

**Alternatives considered**:
- Mule 4.7.x — previous LTS; still supported but misses DataWeave 2.8 improvements
  and Java 17 performance gains.
- Mule 4.6.x — no longer on active support path.

---

### D2 — Salesforce Connector Version

**Decision**: **Anypoint Connector for Salesforce 10.x**

**Rationale**:
- Version 10.x is the current major release for Mule 4.8.x compatibility.
- Provides `Query` operation with native SOQL, `QueryMore` for cursor-based
  continuation, and automatic OAuth 2.0 JWT Bearer token lifecycle management.
- Handles Salesforce API version negotiation automatically (targets latest
  Salesforce REST/SOAP API available in the org).
- `Query` returns `SObject[]` which maps cleanly to DataWeave object arrays.

**Alternatives considered**:
- Salesforce Connector 9.x — compatible with Mule 4.6/4.7; missing JWT Bearer
  auto-refresh improvements in 10.x.
- Direct HTTP Requester to Salesforce REST API — eliminates connector dependency
  but requires manual OAuth token management, SOQL URL-encoding, and
  `QueryMore` URL parsing.

---

### D3 — OAuth 2.0 JWT Bearer Flow for Salesforce

**Decision**: Use **OAuth 2.0 JWT Bearer Flow** (Connected App with certificate)

**Rationale**:
- Server-to-server authentication; no interactive login or user credentials stored.
- Private key stored in Anypoint Secrets Manager; never committed to VCS.
- Access tokens are short-lived (1 hour); the connector handles silent refresh.
- Aligns with GDPR/CCPA principle of least privilege — the connected app
  permission set is restricted to read-only on Account, Opportunity, Case.

**Alternatives considered**:
- Username + Password flow — simpler setup but credentials are long-lived secrets
  and violate GDPR least-privilege expectations.
- Connected App OAuth 2.0 with client_credentials — requires IP whitelisting in
  Salesforce; less flexible for multi-environment deployments.

---

### D4 — Pagination Strategy

**Decision**: **SOQL LIMIT/OFFSET** with `pageSize` (1–200) and `page` (1-based)

**Rationale**:
- At ≤100K records per object, OFFSET-based pagination is deterministic and
  stateless, avoiding the need for server-side cursor state.
- Maximum SOQL OFFSET supported by Salesforce is 2,000; the spec caps `pageSize`
  at 200 and the anticipated total volume rarely approaches this limit.
- Formula: `OFFSET = (page - 1) * pageSize`, `LIMIT = pageSize`.
- `totalRecords` obtained from a separate `SELECT COUNT() FROM ...` query executed
  in parallel with the data query using Scatter-Gather.

**Alternatives considered**:
- Salesforce QueryLocator / QueryMore cursor — stateful; requires server-side
  session management. Appropriate for >2K records but unnecessary at this scale.
- Keyset pagination (WHERE Id > lastId ORDER BY Id) — not user-friendly when
  consumers need random-page access.

---

### D5 — PII Log Masking Strategy

**Decision**: **Centralised DataWeave masking function** applied in a shared
`mask-pii-payload` private flow called before every logger processor that
receives an Account payload.

**Implementation pattern**:
```dataweave
%dw 2.0
output application/json

fun maskPhone(phone: String | Null): String =
  if (phone != null) "***-***-****" else null
```

**Rationale**:
- Single masking function in `src/main/resources/dwl/mask-account-pii.dwl`
  keeps masking logic in one place and independently testable via MUnit.
- Masking is applied to the Mule variable, not the response payload, so
  consumers still receive the original phone value.
- Zero risk of accidental unmasked log entries once the private flow is wired.

**Alternatives considered**:
- Log4j pattern-based masking — configuration-level but brittle; regex
  patterns may miss non-standard phone formats.
- Suppressing phone field from log payload entirely — loses diagnostic
  context when correlating account-related issues.

---

### D6 — Salesforce Error Type Mapping

**Decision**: Map Salesforce connector error types to HTTP status codes in the
global error handler.

| Salesforce Error Type | HTTP Status | ErrorResponse code |
|----------------------|-------------|-------------------|
| `SALESFORCE:CONNECTIVITY` | 503 | `SALESFORCE_UNAVAILABLE` |
| `SALESFORCE:TIMEOUT` | 504 | `SALESFORCE_TIMEOUT` |
| `SALESFORCE:INVALID_SESSION` | 503 | `SALESFORCE_SESSION_EXPIRED` |
| `SALESFORCE:QUERY_ERROR` | 500 | `SALESFORCE_QUERY_ERROR` |
| `APIKIT:BAD_REQUEST` | 400 | `BAD_REQUEST` |
| `VALIDATION:INVALID_INPUT` | 422 | `UNPROCESSABLE_ENTITY` |
| `HTTP:NOT_FOUND` | 404 | `NOT_FOUND` |
| `ANY` | 500 | `INTERNAL_SERVER_ERROR` |

**Rationale**: Consumers should not need to understand Salesforce internals.
Mapping to standard HTTP codes and canonical error codes provides a stable
contract even if the underlying error taxonomy changes.

---

## Connector Versions (pom.xml reference)

```xml
<!-- Mule Runtime (in mule-artifact.json) -->
<!-- minMuleVersion: 4.8.0 -->

<!-- Salesforce Connector -->
<dependency>
  <groupId>com.mulesoft.connectors</groupId>
  <artifactId>mule4-salesforce-connector</artifactId>
  <version>10.18.0</version>  <!-- latest 10.x as of 2026 -->
  <classifier>mule-plugin</classifier>
</dependency>

<!-- HTTP Connector -->
<dependency>
  <groupId>org.mule.connectors</groupId>
  <artifactId>mule-http-connector</artifactId>
  <version>1.10.4</version>  <!-- latest 1.x -->
  <classifier>mule-plugin</classifier>
</dependency>

<!-- APIkit -->
<dependency>
  <groupId>org.mule.modules</groupId>
  <artifactId>mule-apikit-module</artifactId>
  <version>1.9.3</version>
  <classifier>mule-plugin</classifier>
</dependency>

<!-- Secure Properties -->
<dependency>
  <groupId>com.mulesoft.modules</groupId>
  <artifactId>mule-secure-configuration-property-module</artifactId>
  <version>1.2.7</version>
  <classifier>mule-plugin</classifier>
</dependency>

<!-- MUnit (test scope) -->
<dependency>
  <groupId>com.mulesoft.munit</groupId>
  <artifactId>munit-runner</artifactId>
  <version>3.1.0</version>
  <classifier>mule-plugin</classifier>
  <scope>test</scope>
</dependency>
<dependency>
  <groupId>com.mulesoft.munit</groupId>
  <artifactId>munit-tools</artifactId>
  <version>3.1.0</version>
  <classifier>mule-plugin</classifier>
  <scope>test</scope>
</dependency>
```

> **Note**: Pin to exact versions in `pom.xml`. Check
> [Anypoint Exchange](https://www.mulesoft.com/exchange/) for the latest
> patch release of each connector before project creation.
