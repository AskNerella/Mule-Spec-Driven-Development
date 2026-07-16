# Salesforce CRM System API — Data Model

**Feature**: specs/001-sf-crm-data-api
**Date**: 2026-07-16

---

## Overview

This document defines the mapping between Salesforce SObject fields and the
API response schema, the SOQL query templates for each operation, and the
validation rules enforced at the API layer.

---

## Entity Mappings

### Account

**Salesforce SObject**: `Account`

| API Field | Salesforce Field | Type | Nullable | Notes |
|-----------|-----------------|------|----------|-------|
| `id` | `Id` | String(18) | No | Salesforce record ID |
| `name` | `Name` | String | No | Account name |
| `type` | `Type` | String | Yes | Picklist value |
| `industry` | `Industry` | String | Yes | Picklist value |
| `phone` | `Phone` | String | Yes | **PII — masked in logs** |
| `billingCity` | `BillingCity` | String | Yes | Business location |
| `billingCountry` | `BillingCountry` | String | Yes | Business location |
| `createdDate` | `CreatedDate` | DateTime | No | ISO 8601 UTC |
| `lastModifiedDate` | `LastModifiedDate` | DateTime | No | ISO 8601 UTC |

**SOQL template — collection**:
```sql
SELECT Id, Name, Type, Industry, Phone,
       BillingCity, BillingCountry, CreatedDate, LastModifiedDate
FROM Account
[WHERE Name LIKE '%:name%']
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
ORDER BY :sortField :sortOrder
LIMIT :pageSize OFFSET :offset
```

**SOQL template — count**:
```sql
SELECT COUNT() FROM Account
[WHERE Name LIKE '%:name%']
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
```

**SOQL template — single record**:
```sql
SELECT Id, Name, Type, Industry, Phone,
       BillingCity, BillingCountry, CreatedDate, LastModifiedDate
FROM Account
WHERE Id = ':id'
```

---

### Opportunity

**Salesforce SObject**: `Opportunity`

| API Field | Salesforce Field | Type | Nullable | Notes |
|-----------|-----------------|------|----------|-------|
| `id` | `Id` | String(18) | No | Salesforce record ID |
| `name` | `Name` | String | No | Opportunity name |
| `stageName` | `StageName` | String | No | Picklist value |
| `amount` | `Amount` | Decimal | Yes | Currency; null if not set |
| `closeDate` | `CloseDate` | Date | No | ISO 8601 date |
| `accountId` | `AccountId` | String(18) | Yes | Parent Account ID |
| `createdDate` | `CreatedDate` | DateTime | No | ISO 8601 UTC |
| `lastModifiedDate` | `LastModifiedDate` | DateTime | No | ISO 8601 UTC |

**SOQL template — collection**:
```sql
SELECT Id, Name, StageName, Amount, CloseDate,
       AccountId, CreatedDate, LastModifiedDate
FROM Opportunity
[WHERE Name LIKE '%:name%']
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
ORDER BY :sortField :sortOrder
LIMIT :pageSize OFFSET :offset
```

**SOQL template — count**:
```sql
SELECT COUNT() FROM Opportunity
[WHERE Name LIKE '%:name%']
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
```

**SOQL template — single record**:
```sql
SELECT Id, Name, StageName, Amount, CloseDate,
       AccountId, CreatedDate, LastModifiedDate
FROM Opportunity
WHERE Id = ':id'
```

---

### Case

**Salesforce SObject**: `Case`

| API Field | Salesforce Field | Type | Nullable | Notes |
|-----------|-----------------|------|----------|-------|
| `id` | `Id` | String(18) | No | Salesforce record ID |
| `caseNumber` | `CaseNumber` | String | No | Auto-generated; read-only |
| `subject` | `Subject` | String | Yes | Case description |
| `status` | `Status` | String | No | Picklist (New, Open, Closed…) |
| `priority` | `Priority` | String | No | Picklist (Low, Medium, High) |
| `accountId` | `AccountId` | String(18) | Yes | Parent Account ID |
| `contactId` | `ContactId` | String(18) | Yes | Associated Contact ID |
| `createdDate` | `CreatedDate` | DateTime | No | ISO 8601 UTC |
| `lastModifiedDate` | `LastModifiedDate` | DateTime | No | ISO 8601 UTC |

**SOQL template — collection (name filter matches Subject OR CaseNumber)**:
```sql
SELECT Id, CaseNumber, Subject, Status, Priority,
       AccountId, ContactId, CreatedDate, LastModifiedDate
FROM Case
[WHERE (Subject LIKE '%:name%' OR CaseNumber LIKE '%:name%')]
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
ORDER BY :sortField :sortOrder
LIMIT :pageSize OFFSET :offset
```

**SOQL template — count**:
```sql
SELECT COUNT() FROM Case
[WHERE (Subject LIKE '%:name%' OR CaseNumber LIKE '%:name%')]
[AND CreatedDate >= :createdDateFrom]
[AND CreatedDate <= :createdDateTo]
```

**SOQL template — single record**:
```sql
SELECT Id, CaseNumber, Subject, Status, Priority,
       AccountId, ContactId, CreatedDate, LastModifiedDate
FROM Case
WHERE Id = ':id'
```

---

## Shared Response Structures

### PaginatedResponse (wrapper applied to all collection endpoints)

```json
{
  "data": [ /* array of entity objects */ ],
  "pagination": {
    "totalRecords": 1250,
    "pageSize": 25,
    "page": 2,
    "totalPages": 50,
    "hasNextPage": true,
    "hasPreviousPage": true
  }
}
```

### ErrorResponse

```json
{
  "code": "NOT_FOUND",
  "message": "No Account record found for identifier '0011000001AbCdEfG'",
  "correlationId": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
  "timestamp": "2026-07-16T09:30:00.000Z"
}
```

---

## Query Parameter → SOQL Mapping

| Query Parameter | SOQL Clause | Notes |
|----------------|-------------|-------|
| `name` | `WHERE Name LIKE '%value%'` (Account, Opp) | Case-insensitive via SOQL LIKE |
| `name` (Case) | `WHERE (Subject LIKE '%v%' OR CaseNumber LIKE '%v%')` | OR logic for Case |
| `createdDateFrom` | `AND CreatedDate >= YYYY-MM-DDT00:00:00Z` | Date boundary inclusive; start of day UTC |
| `createdDateTo` | `AND CreatedDate <= YYYY-MM-DDT23:59:59Z` | Date boundary inclusive; end of day UTC |
| `sortBy=name` | `ORDER BY Name` | Account/Opp: Name field; Case: Subject field |
| `sortBy=createdDate` | `ORDER BY CreatedDate` | All objects |
| `sortOrder=asc` | `ASC` | |
| `sortOrder=desc` | `DESC` | Default when no sortOrder supplied |
| `pageSize` | `LIMIT pageSize` | Default: 25; max: 200 |
| `page` | `OFFSET (page-1)*pageSize` | 1-based; default: 1 |

---

## Validation Rules

| Parameter | Rule | Error |
|-----------|------|-------|
| `createdDateFrom`, `createdDateTo` | Must match `YYYY-MM-DD` | 400 BAD_REQUEST |
| `createdDateFrom` > `createdDateTo` | From must be ≤ To | 400 BAD_REQUEST |
| `sortBy` | Must be `name` or `createdDate` | 400 BAD_REQUEST |
| `sortOrder` | Must be `asc` or `desc` | 400 BAD_REQUEST |
| `pageSize` | Integer 1–200 | 400 BAD_REQUEST |
| `page` | Integer ≥ 1 | 400 BAD_REQUEST |
| `{id}` (path param) | 15 or 18 character Salesforce ID | 400 BAD_REQUEST |

> **Note**: APIkit Router validates RAML-declared parameter types and patterns
> automatically. The `VALIDATION:INVALID_INPUT` sub-flow handles cross-field
> rules (e.g., date range inversion) that RAML cannot express.

---

## SOQL Sort Field Resolution

DataWeave resolves the `sortBy` query parameter to the correct Salesforce field name:

| `sortBy` value | Account | Opportunity | Case |
|---------------|---------|-------------|------|
| `name` | `Name` | `Name` | `Subject` |
| `createdDate` | `CreatedDate` | `CreatedDate` | `CreatedDate` |