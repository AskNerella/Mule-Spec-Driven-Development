# Salesforce CRM System API — Quickstart Validation Guide

**Feature**: specs/001-sf-crm-data-api
**Date**: 2026-07-16
**RAML Contract**: [contracts/sf-crm-system-api-v1.raml](contracts/sf-crm-system-api-v1.raml)
**Data Model**: [data-model.md](data-model.md)

---

## Prerequisites

Before running any validation scenario, confirm:

| Prerequisite | Check |
|-------------|-------|
| Mule application deployed to target environment | `GET /api/v1/health` returns `200 {"status":"UP"}` |
| API Manager instance created and `apiId` configured | API visible in API Manager > APIs |
| Client-ID enforcement policy applied | Unauthenticated request returns `401` |
| Rate limiting policy applied (1,000 req/min baseline) | Exceeding quota returns `429` with `Retry-After` |
| Connected App (OAuth JWT) configured in Salesforce | Application starts without `SALESFORCE:INVALID_SESSION` error |
| Test consumer credentials (`client_id`, `client_secret`) provisioned | Consumer application registered in API Manager |
| DPA signed for test consumer | Confirmed with legal/privacy team |

---

## Base URL

| Environment | Base URL |
|-------------|----------|
| Dev | `https://dev.api.internal/v1` |
| UAT | `https://uat.api.internal/v1` |
| Prod | `https://prod.api.internal/v1` |

All examples below use `{{BASE_URL}}` as a placeholder.

---

## Scenario 1 — Health Check

**Purpose**: Confirm the application is running and healthy.

```bash
curl -s -o /dev/null -w "%{http_code}" \
  {{BASE_URL}}/health
```

**Expected**: `200 OK` with body `{"status":"UP"}`

---

## Scenario 2 — Authentication Gate

**Purpose**: Confirm unauthenticated requests are rejected (FR-09).

```bash
curl -s -w "\n%{http_code}" \
  {{BASE_URL}}/accounts
```

**Expected**: `401 Unauthorized` with canonical ErrorResponse body.
`code` = `UNAUTHORIZED`.

---

## Scenario 3 — Get Accounts (no filter)

**Purpose**: Confirm FR-01 — default pagination returns 25 records, newest first.

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  -H "X-Correlation-ID: test-scenario-3" \
  "{{BASE_URL}}/accounts"
```

**Expected**:
- `200 OK`
- `data` array with ≤ 25 Account objects
- `pagination.pageSize` = 25, `pagination.page` = 1
- `X-Correlation-ID: test-scenario-3` in response headers
- `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset` present
- Records ordered by `createdDate` descending (newest first)

---

## Scenario 4 — Get Accounts Filtered by Name

**Purpose**: Confirm FR-01 name filter returns only matching records (SC-2).

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?name=Acme"
```

**Expected**:
- `200 OK`
- All `data[*].name` values contain "Acme" (case-insensitive)
- No records with names not containing "Acme" in the response

---

## Scenario 5 — Get Accounts Filtered by Date Range

**Purpose**: Confirm FR-01 date range filter (SC-3) and boundary inclusivity.

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?createdDateFrom=2026-01-01&createdDateTo=2026-06-30"
```

**Expected**:
- `200 OK`
- All `data[*].createdDate` values fall between `2026-01-01T00:00:00Z` and
  `2026-06-30T23:59:59Z` (inclusive)
- No records outside this window

---

## Scenario 6 — Get Accounts Sorted by Name Ascending

**Purpose**: Confirm FR-01 sort correctness (SC-4).

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?sortBy=name&sortOrder=asc"
```

**Expected**:
- `200 OK`
- `data` array is in alphabetical order by `name` (A → Z)

---

## Scenario 7 — Get Single Account by ID

**Purpose**: Confirm FR-02 single-record retrieval.

```bash
# Replace with a real Account ID from Scenario 3 response
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts/0011000001AbCdEfG01"
```

**Expected**:
- `200 OK` with full Account object
- All fields defined in the data model present

**Not-found variant** (invalid ID):
```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts/0000000000000000000"
```
**Expected**: `404 Not Found`, `code` = `NOT_FOUND`

---

## Scenario 8 — Input Validation (invalid sortBy)

**Purpose**: Confirm FR-07 rejects invalid parameter values (SC-5).

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?sortBy=invalidField"
```

**Expected**: `400 Bad Request`, `code` = `BAD_REQUEST`, message identifies
`sortBy` as the offending parameter.

---

## Scenario 9 — Input Validation (invalid date range)

**Purpose**: Confirm FR-07 cross-field date range validation.

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?createdDateFrom=2026-12-31&createdDateTo=2026-01-01"
```

**Expected**: `400 Bad Request`, `code` = `BAD_REQUEST`, message states that
`createdDateFrom` must be earlier than or equal to `createdDateTo`.

---

## Scenario 10 — Get Opportunities (name filter + sort)

**Purpose**: Confirm FR-03 Opportunity endpoint works end-to-end.

```bash
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/opportunities?name=Renewal&sortBy=name&sortOrder=asc"
```

**Expected**:
- `200 OK`
- All `data[*].name` values contain "Renewal"
- Records sorted alphabetically by name

---

## Scenario 11 — Get Cases (name matches subject OR case number)

**Purpose**: Confirm FR-05 Case OR-logic filter (Q3 clarification).

```bash
# Filter by a known case number prefix
curl -s -w "\n%{http_code}" \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/cases?name=00001"
```

**Expected**:
- `200 OK`
- `data` contains cases where `caseNumber` OR `subject` contains "00001"

---

## Scenario 12 — Rate Limit Enforcement

**Purpose**: Confirm FR-11 returns `429` when quota exceeded (SC-11).

```bash
# Send rapid requests until 429 is returned
for i in $(seq 1 1010); do
  curl -s -o /dev/null -w "%{http_code}\n" \
    -H "client_id: {{CLIENT_ID}}" \
    -H "client_secret: {{CLIENT_SECRET}}" \
    "{{BASE_URL}}/accounts"
done | grep 429 | head -5
```

**Expected**: At least one `429 Too Many Requests` response after the quota is
exceeded. The `429` response MUST include a `Retry-After` header.

---

## Scenario 13 — PII Log Masking Verification

**Purpose**: Confirm FR-12 — phone numbers are masked in log output (SC-12).

1. Make a request to `GET {{BASE_URL}}/accounts` and note an Account with a
   non-null `phone` value in the response.
2. Open Anypoint Monitoring > Logs for the application.
3. Search for that account's name in the logs.

**Expected**: The `phone` field in any log entry appears as `***-***-****`.
The unmasked phone number from the response MUST NOT appear anywhere in the
log output.

---

## Scenario 14 — Pagination Traversal (no duplicates, no gaps)

**Purpose**: Confirm SC-8 — reliable pagination navigation.

```bash
# Page 1
curl -s -H "client_id: {{CLIENT_ID}}" -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?pageSize=10&page=1" | jq '[.data[].id]'

# Page 2
curl -s -H "client_id: {{CLIENT_ID}}" -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?pageSize=10&page=2" | jq '[.data[].id]'
```

**Expected**:
- No `id` values appear in both pages.
- `pagination.hasPreviousPage` = `false` on page 1.
- `pagination.hasNextPage` = `true` on page 1 (if total > 10).
- `pagination.hasPreviousPage` = `true` on page 2.

---

## Scenario 15 — Correlation ID Generation

**Purpose**: Confirm SC-10 — API generates a correlation ID when none is provided.

```bash
curl -s -D - \
  -H "client_id: {{CLIENT_ID}}" \
  -H "client_secret: {{CLIENT_SECRET}}" \
  "{{BASE_URL}}/accounts?pageSize=1" | grep -i x-correlation-id
```

**Expected**: `X-Correlation-ID` header is present in the response with a
non-empty UUID value even though no `X-Correlation-ID` was sent in the request.

---

## Acceptance Gate Summary

All scenarios must pass before promoting to the next environment.

| Scenario | FR / SC | Pass Criteria |
|----------|---------|---------------|
| 1 — Health Check | — | 200 `{"status":"UP"}` |
| 2 — Auth Gate | FR-09 | 401 for unauthenticated request |
| 3 — Get Accounts (default) | FR-01 | 200, 25 records, correct sort |
| 4 — Name Filter | FR-01, SC-2 | Only matching names returned |
| 5 — Date Range Filter | FR-01, SC-3 | Only in-range dates returned |
| 6 — Sort | FR-01, SC-4 | Correct alphabetical order |
| 7 — Single Account | FR-02 | 200 full record; 404 for bad ID |
| 8 — Invalid sortBy | FR-07, SC-5 | 400 with descriptive message |
| 9 — Invalid date range | FR-07, SC-5 | 400 for from > to |
| 10 — Opportunities | FR-03 | 200, filtered and sorted |
| 11 — Cases OR filter | FR-05 | Subject OR case number matches |
| 12 — Rate limit | FR-11, SC-11 | 429 + Retry-After after quota |
| 13 — PII masking | FR-12, SC-12 | Phone masked in logs |
| 14 — Pagination | SC-8 | No duplicates or gaps across pages |
| 15 — Correlation ID | FR-10, SC-10 | UUID generated when absent |
