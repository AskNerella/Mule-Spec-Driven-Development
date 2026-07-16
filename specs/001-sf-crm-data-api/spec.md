# Salesforce CRM Data API — Feature Specification

**Spec Version**: 1.0.0
**Date**: 2026-07-16
**Author**: MuleSoft Developer Agent
**Status**: Draft

---

## Overview

This feature delivers a REST API that surfaces Salesforce CRM data — Accounts,
Opportunities, and Cases — to internal and partner consumers. Consumers can
retrieve collections of records or a single record by identifier. Every
collection endpoint supports filtering by Name and Created Date as well as
sorting, giving consumers precisely the records they need without bespoke
downstream queries.

---

## Clarifications

### Session 2026-07-16

- Q: What is the approximate scale of records per object in the Salesforce org? → A: Thousands — up to 100 K records per object.
- Q: Should the API enforce per-consumer rate limits? → A: Yes — enforce a rate limit per registered consumer via API Manager policy.
- Q: Should the Cases collection name filter match subject, case number, or both? → A: Both — filter matches subject OR case number (either match returns the record).
- Q: What is the required availability SLA for this API? → A: 24/7 — 99.9% monthly uptime (≤ 43 min unplanned downtime per month).
- Q: What level of PII handling and regulatory compliance is required? → A: Full GDPR/CCPA compliance — data minimisation, log masking, no response caching, and signed DPA required per consumer.

---

## Business Context

Salesforce holds the authoritative records for customers (Accounts),
sales pipeline items (Opportunities), and support tickets (Cases). Downstream
teams (analytics, portals, partner integrations) currently require direct
Salesforce access or manual exports to read this data. A governed API layer
centralises access, enforces consistent filtering and sorting behaviour, and
insulates consumers from Salesforce schema changes.

---

## User Scenarios

### Scenario 1 — Retrieve Accounts by Name

A portal application displays a customer search page. The user types part of a
company name and the portal fetches matching Accounts, sorted by most recently
created first.

**Given** a consumer calls the Accounts collection endpoint with a partial name
filter and sort by Created Date descending
**When** the request is processed
**Then** the response contains only Accounts whose name contains the filter
value, ordered newest-first, with pagination metadata.

---

### Scenario 2 — Retrieve Accounts by Date Range

A reporting tool needs all Accounts created during a specific quarter.

**Given** a consumer provides a Created Date range (from/to)
**When** the request is processed
**Then** the response contains only Accounts created within that date range,
with no records outside the window included.

---

### Scenario 3 — Retrieve a Single Account

A consumer displays a full Account detail page.

**Given** a consumer provides a valid Account identifier
**When** the request is processed
**Then** the response contains the full Account record for that identifier.

---

### Scenario 4 — Retrieve Opportunities with Filtering and Sorting

A sales dashboard retrieves open Opportunities for a given name search, sorted
alphabetically.

**Given** a consumer filters Opportunities by name and requests ascending
alphabetical sort
**When** the request is processed
**Then** the response contains matching Opportunities in alphabetical order
by name.

---

### Scenario 5 — Retrieve Cases by Date Range

A support manager exports all Cases opened this month.

**Given** a consumer provides a Created Date range for Cases
**When** the request is processed
**Then** the response contains only Cases created within the specified dates,
with accurate pagination.

---

### Scenario 6 — Retrieve a Single Opportunity or Case

A consumer displays a detail view for one Opportunity or one Case.

**Given** a consumer provides a valid Opportunity or Case identifier
**When** the request is processed
**Then** the response contains the full record for that identifier.

---

### Scenario 7 — Invalid or Missing Parameters

A consumer submits a request with an unrecognised sort field or a malformed
date.

**Given** a consumer provides an invalid parameter value
**When** the request is processed
**Then** the API returns a structured error response with a descriptive message
identifying the offending parameter, and no Salesforce query is made.

---

## Functional Requirements

### FR-01 — Account Collection Endpoint

The API MUST expose an endpoint that returns a paginated list of Salesforce
Account records.

**Acceptance criteria**:
- Returns a list of Account records with at minimum: identifier, name, type,
  industry, phone, billing city, billing country, and created date.
- Supports filtering by a partial or full name match (case-insensitive).
- Supports filtering by created date range (from date, to date, or both).
- Supports sorting by name (ascending, descending).
- Supports sorting by created date (ascending, descending).
- When no filter is supplied, all accessible Accounts are returned (subject
  to pagination limits).
- Returns pagination metadata: total record count, current page, page size,
  and indicators for next/previous pages.

---

### FR-02 — Account Detail Endpoint

The API MUST expose an endpoint that returns a single Account record by its
unique identifier.

**Acceptance criteria**:
- Returns the full Account record when a valid identifier is provided.
- Returns a structured not-found error when the identifier does not match any
  record.

---

### FR-03 — Opportunity Collection Endpoint

The API MUST expose an endpoint that returns a paginated list of Salesforce
Opportunity records.

**Acceptance criteria**:
- Returns a list of Opportunity records with at minimum: identifier, name,
  stage, amount, close date, associated Account identifier, and created date.
- Supports filtering by a partial or full opportunity name match
  (case-insensitive).
- Supports filtering by created date range (from date, to date, or both).
- Supports sorting by name (ascending, descending).
- Supports sorting by created date (ascending, descending).
- Returns pagination metadata consistent with FR-01.

---

### FR-04 — Opportunity Detail Endpoint

The API MUST expose an endpoint that returns a single Opportunity record by
its unique identifier.

**Acceptance criteria**:
- Returns the full Opportunity record when a valid identifier is provided.
- Returns a structured not-found error when the identifier does not match any
  record.

---

### FR-05 — Case Collection Endpoint

The API MUST expose an endpoint that returns a paginated list of Salesforce
Case records.

**Acceptance criteria**:
- Returns a list of Case records with at minimum: identifier, case number,
  subject, status, priority, associated Account identifier, and created date.
- Supports filtering by name: a partial or full match against the case
  **subject** field OR the **case number** field (case-insensitive OR logic —
  a record is returned if either field contains the supplied value).
- Supports filtering by created date range (from date, to date, or both).
- Supports sorting by name / subject (ascending, descending).
- Supports sorting by created date (ascending, descending).
- Returns pagination metadata consistent with FR-01.

---

### FR-06 — Case Detail Endpoint

The API MUST expose an endpoint that returns a single Case record by its
unique identifier.

**Acceptance criteria**:
- Returns the full Case record when a valid identifier is provided.
- Returns a structured not-found error when the identifier does not match any
  record.

---

### FR-07 — Input Validation

The API MUST validate all query parameters before executing any data retrieval.

**Acceptance criteria**:
- Date parameters MUST conform to ISO 8601 date format (`YYYY-MM-DD`);
  non-conforming values return a `400 Bad Request` with a descriptive message.
- `sortBy` values MUST be restricted to `name` and `createdDate`; any other
  value returns a `400 Bad Request`.
- `sortOrder` values MUST be restricted to `asc` and `desc`; any other value
  returns a `400 Bad Request`.
- `pageSize` MUST be a positive integer between 1 and 200; out-of-range values
  return a `400 Bad Request`.
- When `createdDateFrom` and `createdDateTo` are both provided,
  `createdDateFrom` MUST be earlier than or equal to `createdDateTo`; invalid
  ranges return a `400 Bad Request`.

---

### FR-08 — Consistent Error Responses

All error conditions MUST return a structured error response.

**Acceptance criteria**:
- Every error response contains: error code, human-readable message, a
  correlation identifier, and a timestamp.
- HTTP status codes align with standard semantics: `400` (bad request),
  `401` (unauthorized), `403` (forbidden), `404` (not found), `429` (too many
  requests), `500` (internal server error).
- Internal system error details (stack traces, query strings) are NEVER
  exposed in error responses.

---

### FR-09 — Authentication & Authorisation

Access to all endpoints MUST be restricted to authorised consumers.

**Acceptance criteria**:
- Unauthenticated requests return `401 Unauthorized`.
- Authenticated requests from consumers without the required permissions
  return `403 Forbidden`.
- Authentication credentials are validated on every request.

---

### FR-11 — Consumer Rate Limiting

The API MUST enforce a per-consumer request rate limit to protect Salesforce
API governor limits and ensure equitable access across all registered consumers.

**Acceptance criteria**:
- Each registered consumer MUST be assigned a rate limit enforced at the API
  gateway layer via an API Manager rate-limiting policy.
- The default rate limit MUST be documented in the API Manager policy
  configuration; a starting baseline of 1,000 requests per minute per consumer
  is recommended and MUST be agreed with the operations team before go-live.
- Requests that exceed the consumer's rate limit MUST receive `429 Too Many
  Requests` with a `Retry-After` header indicating when the consumer may retry.
- Rate limit headers (`X-RateLimit-Limit`, `X-RateLimit-Remaining`,
  `X-RateLimit-Reset`) MUST be included in every response to allow consumers
  to self-govern their request cadence.
- Rate limit thresholds MUST be configurable per consumer without requiring a
  deployment; changes take effect within one API Manager policy sync cycle.

---

### FR-12 — Data Privacy & Regulatory Compliance

The API MUST comply with applicable data privacy regulations (GDPR, CCPA) for
all personal data included in response payloads. Account records include fields
that may constitute PII (phone number, billing address) and MUST be handled
accordingly.

**Acceptance criteria**:
- The `phone` field and any other direct-contact fields MUST be masked in all
  log output (e.g., replaced with `"***-***-****"`); the unmasked value MUST
  NOT appear in any log, audit trail, or monitoring metric.
- The API MUST NOT cache response payloads containing PII fields beyond the
  duration of a single request-response cycle.
- Consumer applications MUST have a signed **Data Processing Agreement (DPA)**
  on file before API credentials are provisioned; the API management platform
  MUST block credential issuance until DPA status is confirmed.
- The API MUST implement data minimisation: response payloads MUST include only
  the fields defined in the Key Entities section; no additional Salesforce
  fields containing PII may be added without a privacy review and spec update.
- Consumers are contractually responsible for handling, storing, and processing
  API response data in compliance with GDPR, CCPA, and any other applicable
  regulations in their jurisdictions.
- A Privacy Impact Assessment (PIA) MUST be completed and signed off before
  the API is deployed to any production environment.

---

### FR-10 — Correlation Identifier Propagation

Every request and response MUST carry a correlation identifier to enable
end-to-end traceability.

**Acceptance criteria**:
- If the consumer provides a correlation identifier in the request, the same
  value is reflected in the response.
- If no correlation identifier is provided, the API generates one and includes
  it in the response.
- All log entries for a request reference the same correlation identifier.

---

## Key Entities

### Account

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique Salesforce record identifier |
| `name` | String | Account / company name |
| `type` | String | Account type (e.g., Customer, Partner) |
| `industry` | String | Industry classification |
| `phone` | String | Primary contact phone number |
| `billingCity` | String | City from billing address |
| `billingCountry` | String | Country from billing address |
| `createdDate` | DateTime (ISO 8601) | Record creation timestamp |
| `lastModifiedDate` | DateTime (ISO 8601) | Last modification timestamp |

### Opportunity

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique Salesforce record identifier |
| `name` | String | Opportunity name |
| `stageName` | String | Current pipeline stage |
| `amount` | Decimal | Expected deal value |
| `closeDate` | Date (ISO 8601) | Anticipated close date |
| `accountId` | String | Identifier of the associated Account |
| `createdDate` | DateTime (ISO 8601) | Record creation timestamp |
| `lastModifiedDate` | DateTime (ISO 8601) | Last modification timestamp |

### Case

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique Salesforce record identifier |
| `caseNumber` | String | Human-readable case reference number |
| `subject` | String | Brief description of the case |
| `status` | String | Current case status (e.g., New, In Progress, Closed) |
| `priority` | String | Case priority (e.g., Low, Medium, High) |
| `accountId` | String | Identifier of the associated Account |
| `contactId` | String | Identifier of the associated Contact |
| `createdDate` | DateTime (ISO 8601) | Record creation timestamp |
| `lastModifiedDate` | DateTime (ISO 8601) | Last modification timestamp |

### Pagination Metadata

| Field | Type | Description |
|-------|------|-------------|
| `totalRecords` | Integer | Total number of records matching the filter |
| `pageSize` | Integer | Number of records returned in this response |
| `page` | Integer | Current page number (1-based) |
| `totalPages` | Integer | Total number of pages |
| `hasNextPage` | Boolean | Whether a subsequent page exists |
| `hasPreviousPage` | Boolean | Whether a preceding page exists |

### Error Response

| Field | Type | Description |
|-------|------|-------------|
| `code` | String | Machine-readable error code |
| `message` | String | Human-readable error description |
| `correlationId` | String | Unique identifier for this request |
| `timestamp` | DateTime (ISO 8601) | Time at which the error occurred |

---

## Success Criteria

1. **Availability**: The API MUST maintain 99.9% monthly uptime measured on a
   24/7 basis (no more than 43 minutes of unplanned downtime per calendar
   month). Planned maintenance windows are excluded from this calculation and
   MUST be communicated to consumers with a minimum 48-hour notice. All six
   endpoints — Accounts, Opportunities, and Cases (collection and detail) —
   MUST be available within this SLA.

2. **Filter accuracy — name**: Filtering by name returns only records whose
   name contains the supplied string (case-insensitive). No records outside
   the filter are present in the response, and no matching records are missing.

3. **Filter accuracy — date range**: Filtering by Created Date range returns
   only records with a Created Date that falls within the specified window
   (inclusive of boundary dates). Zero records fall outside the range.

4. **Sort correctness**: When sort parameters are supplied, all records in the
   response appear in the specified order. Applying the same sort repeatedly
   yields identical ordering.

5. **Input validation**: Invalid parameter values (malformed dates, unrecognised
   sort fields, out-of-range page size) result in a `400 Bad Request` response
   with a descriptive error message. No data retrieval occurs for invalid inputs.

6. **Authentication enforcement**: Requests without valid credentials receive
   `401 Unauthorized` within 500 ms. Requests with insufficient permissions
   receive `403 Forbidden`.

7. **Response time**: 95th-percentile response time for collection endpoints
   is under 3 seconds under normal load. Detail endpoints respond in under
   1 second at the 95th percentile.

8. **Pagination reliability**: Page navigation is consistent — no records are
   duplicated across pages and no records are skipped when iterating through
   all pages sequentially.

9. **Error response consistency**: Every error condition returns a response
   conforming to the canonical error schema (code, message, correlationId,
   timestamp). Internal system details are never exposed.

10. **Correlation traceability**: Every response — success or error — carries
    a correlation identifier matching the value supplied by the consumer, or
    a newly generated value if none was provided.

11. **Rate limit enforcement**: Consumers that exceed their assigned rate limit
    receive `429 Too Many Requests` with a `Retry-After` header. Rate limit
    headers are present in every response. No consumer can single-handedly
    exhaust the Salesforce org's API call quota.

12. **Privacy compliance**: PII fields (phone number) are masked in all log
    output with zero occurrences of unmasked values in any log or metric store.
    No consumer can obtain API credentials without a signed DPA on file. A PIA
    is completed and approved before production deployment.

---

## Assumptions

- **Authentication mechanism**: Client credentials (consumer key / secret) are
  used for authentication, enforced at the API gateway level. This is the
  standard pattern for server-to-server integration and does not require
  end-user login flows.
- **Salesforce data access**: The API can read all Accounts, Opportunities, and
  Cases visible to a dedicated integration user in Salesforce. Row-level
  security is governed by Salesforce sharing rules; the API does not implement
  additional record-level filtering beyond what the integration user can see.
- **Default page size**: If the consumer does not specify a page size, the API
  defaults to 25 records per page.
- **Default sort**: If no sort parameters are specified, records are returned
  in descending Created Date order (newest first).
- **Name filter behaviour**: Name filtering uses a "contains" match, not an
  exact or "starts with" match, unless the consumer wraps the query in explicit
  anchors (not exposed in this version).
- **Read-only API**: This API exposes read operations only. Create, update,
  and delete operations are out of scope for this feature.
- **Date-only filter granularity**: Created Date filters accept date values
  (`YYYY-MM-DD`) rather than date-time values. The from-date is inclusive from
  the start of that day (00:00:00 UTC); the to-date is inclusive to end of
  that day (23:59:59 UTC).
- **Field availability**: The fields listed in Key Entities are the minimum
  guaranteed fields; additional Salesforce standard fields may be included in
  responses but are not guaranteed by this specification.
- **Data volume scale**: Total records per Salesforce object (Account,
  Opportunity, Case) is assumed to be in the thousands, up to a maximum of
  100,000 records per object. Unfiltered paginated retrieval is feasible within
  this scale and the p95 ≤ 3 s response time target. If volume grows beyond
  100,000 records per object, a dedicated bulk-retrieval capability should be
  evaluated as a separate feature.
- **PII classification**: The `phone` field on Account records is classified as
  PII and MUST be masked in all log output. Billing address fields
  (`billingCity`, `billingCountry`) are treated as business location data and
  are not subject to masking, but are subject to data minimisation rules.
  Opportunity and Case objects do not contain PII fields in the defined schema.

---

## Out of Scope

- Create, update, or delete operations on any Salesforce object.
- Real-time event streaming or webhook notifications for record changes.
- Support for Salesforce custom objects or custom fields (standard objects only).
- Bulk data export or large-batch retrieval (not required at the assumed scale
  of ≤ 100,000 records per object; addressed as a separate feature if volume
  grows beyond this threshold).
- User-facing UI or portal functionality.
- Multi-org Salesforce support (single Salesforce org only).

---

## Dependencies

- Access to the target Salesforce org with an integration user account that
  has read permission on Account, Opportunity, and Case objects.
- A registered API consumer application and credentials provisioned in the
  API management platform before the API can be consumed.
- Agreed field mapping between Salesforce field names and API response field
  names, signed off by the Salesforce CRM team prior to implementation.
- Completed Privacy Impact Assessment (PIA) signed off by the Data Protection
  Officer (or equivalent privacy authority) before production deployment.
- Signed Data Processing Agreement (DPA) template approved by the legal team;
  all consumer applications must countersign before receiving API credentials.

---

## Open Questions

_No open questions remain. All previously identified ambiguities have been resolved through the clarification session on 2026-07-16._
