# Salesforce CRM System API — Technical Design Document

**Version**: 1.0.0
**Date**: 2026-07-16

---

## Architecture Overview

```
Consumer
   │ HTTPS + client_id/secret
   ▼
Anypoint API Manager
   │ Client-ID Enforcement + Rate Limiting (1,000 req/min)
   ▼
sf-crm-system-api (Mule 4.11.0 / CloudHub 2.0)
   │ Salesforce Connector 10.x + OAuth 2.0 JWT Bearer
   ▼
Salesforce Org (Account, Opportunity, Case SObjects)
```

**API Tier**: System API (P2 — API-led connectivity)

---

## Project Structure

```
sf-crm-system-api/
  src/main/mule/
    global.xml                     # All configs, error handler, global-property
    sf-crm-system-api.xml          # APIkit router, health check, date-range sub-flow
    implementations/
      get-accounts.xml             # GET /accounts, GET /accounts/{id}
      get-opportunities.xml        # GET /opportunities, GET /opportunities/{id}
      get-cases.xml                # GET /cases, GET /cases/{id}
  src/main/resources/
    api/                           # RAML 1.0 spec + types + traits
    certs/                         # TLS keystores
    config/                        # config.yaml, config-<env>.yaml
    dwl/                           # DataWeave transformation scripts
  docs/                            # This folder
  pom.xml                          # Connector deps (Salesforce 10.18.0, HTTP 1.10.4, APIkit 1.9.3)
  mule-artifact.json               # minMuleVersion: 4.11.0, Java 17
```

---

## System Connections

| System | Protocol | Auth | Purpose |
|--------|----------|------|---------|
| Salesforce | HTTPS REST / SOQL | OAuth 2.0 JWT Bearer (Connected App) | Query Account, Opportunity, Case SObjects |
| Anypoint API Manager | N/A (inline) | Client-ID Enforcement Policy | Consumer authentication + rate limiting |

---

## Authentication Design

**Consumer → API**: Client-ID Enforcement policy via Anypoint API Manager.
Consumers present `client_id` and `client_secret` headers; credentials are
validated by the API Manager gateway before the request reaches Mule.

**Mule → Salesforce**: OAuth 2.0 JWT Bearer Flow.
- Salesforce Connected App configured with a certificate.
- Private key stored in Anypoint Secrets Manager (`salesforce.privateKey`).
- Connector handles silent token refresh (1-hour expiry).
- `consumerKey`, `username` stored in `config-<env>.yaml`.

---

## Data Model & Entity Mappings

### Account: Salesforce → API Response

| SF Field | API Field | Type | Notes |
|----------|-----------|------|-------|
| `Id` | `id` | String(18) | Salesforce record ID |
| `Name` | `name` | String | Account name |
| `Type` | `type` | String | Picklist; nullable |
| `Industry` | `industry` | String | Picklist; nullable |
| `Phone` | `phone` | String | **PII — masked in logs** |
| `BillingCity` | `billingCity` | String | Nullable |
| `BillingCountry` | `billingCountry` | String | Nullable |
| `CreatedDate` | `createdDate` | DateTime ISO 8601 | |
| `LastModifiedDate` | `lastModifiedDate` | DateTime ISO 8601 | |

### Opportunity: Salesforce → API Response

| SF Field | API Field | Type | Notes |
|----------|-----------|------|-------|
| `Id` | `id` | String(18) | |
| `Name` | `name` | String | |
| `StageName` | `stageName` | String | |
| `Amount` | `amount` | Decimal | Nullable |
| `CloseDate` | `closeDate` | Date ISO 8601 | |
| `AccountId` | `accountId` | String(18) | Nullable |
| `CreatedDate` | `createdDate` | DateTime ISO 8601 | |
| `LastModifiedDate` | `lastModifiedDate` | DateTime ISO 8601 | |

### Case: Salesforce → API Response

| SF Field | API Field | Type | Notes |
|----------|-----------|------|-------|
| `Id` | `id` | String(18) | |
| `CaseNumber` | `caseNumber` | String | Auto-generated |
| `Subject` | `subject` | String | Nullable |
| `Status` | `status` | String | Picklist |
| `Priority` | `priority` | String | Picklist |
| `AccountId` | `accountId` | String(18) | Nullable |
| `ContactId` | `contactId` | String(18) | Nullable |
| `CreatedDate` | `createdDate` | DateTime ISO 8601 | |
| `LastModifiedDate` | `lastModifiedDate` | DateTime ISO 8601 | |

---

## Error Handling Strategy

All errors are handled by the `global-error-handler` in `global.xml`.

| Error Type | HTTP Status | `code` |
|-----------|-------------|--------|
| `SALESFORCE:CONNECTIVITY` | 503 | `SALESFORCE_UNAVAILABLE` |
| `SALESFORCE:TIMEOUT` | 504 | `SALESFORCE_TIMEOUT` |
| `SALESFORCE:INVALID_SESSION` | 503 | `SALESFORCE_SESSION_EXPIRED` |
| `SALESFORCE:QUERY_ERROR` | 500 | `SALESFORCE_QUERY_ERROR` |
| `APIKIT:BAD_REQUEST` | 400 | `BAD_REQUEST` |
| `VALIDATION:INVALID_INPUT` | 422 | `UNPROCESSABLE_ENTITY` |
| `HTTP:NOT_FOUND` | 404 | `NOT_FOUND` |
| `ANY` | 500 | `INTERNAL_SERVER_ERROR` |

---

## Deployment Architecture

- **Runtime**: Mule 4.11.0 / Java 17
- **Platform**: CloudHub 2.0 (managed)
- **Workers**: dev 0.1 vCore, uat 0.2 vCore, prod 0.5 vCore
- **API Manager**: Client-ID enforcement + SLA-based rate limiting (1,000 req/min default)
- **Secrets**: Anypoint Secrets Manager for SF private key; Secure Properties for non-prod
