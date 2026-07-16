# Salesforce CRM System API — Product Requirements Document

**Version**: 1.0.0
**Date**: 2026-07-16
**Status**: Active

---

## Business Context

Salesforce holds the authoritative records for customers (Accounts), sales
pipeline items (Opportunities), and support tickets (Cases). Downstream teams
(analytics, portals, partner integrations) currently require direct Salesforce
access or manual exports. This API provides a governed, read-only integration
layer that centralises access, enforces consistent filtering/sorting, and
insulates consumers from Salesforce schema changes.

---

## Consumer Types

| Consumer | Channel | Typical usage |
|----------|---------|---------------|
| Internal Portal | Web app | Customer search, case lookup |
| Analytics Tool | Batch | Period-based account/opportunity exports |
| Partner Integration | Server-to-server | Opportunity pipeline sync |
| Monitoring Agent | Automated | Scheduled BAT tests, health checks |

---

## Functional Requirements

### Accounts
- Expose `GET /api/v1/accounts` — filterable by name (contains), created date range; sortable by name or created date; paginated
- Expose `GET /api/v1/accounts/{id}` — single Account by Salesforce ID

### Opportunities
- Expose `GET /api/v1/opportunities` — same filter/sort/pagination capabilities
- Expose `GET /api/v1/opportunities/{id}` — single Opportunity by Salesforce ID

### Cases
- Expose `GET /api/v1/cases` — name filter matches **Subject OR CaseNumber** (OR logic); same sort/pagination
- Expose `GET /api/v1/cases/{id}` — single Case by Salesforce ID

### Cross-cutting
- All endpoints enforce client-ID authentication via Anypoint API Manager
- Per-consumer rate limiting: 1,000 requests/minute baseline
- Canonical error responses (`code`, `message`, `correlationId`, `timestamp`)
- Health check verifies Salesforce connectivity (`GET /api/v1/health`)

---

## Non-Functional Requirements

| Requirement | Target |
|------------|--------|
| Availability | 99.9% monthly (≤ 43 min downtime/month), 24/7 |
| Collection p95 latency | ≤ 3,000 ms |
| Detail p95 latency | ≤ 1,000 ms |
| Data volume per object | ≤ 100,000 records |
| Default page size | 25 (max 200) |
| Compliance | GDPR / CCPA — phone PII masked in logs; DPA per consumer |

---

## Out of Scope

- Create, update, delete operations on Salesforce objects
- Real-time streaming or webhooks
- Salesforce custom objects or custom fields
- Bulk data export (separate feature if volume exceeds 100K records)
- User-facing UI
- Multi-org Salesforce support