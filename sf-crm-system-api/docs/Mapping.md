# Salesforce CRM System API — Field Mapping Reference

> **P10 Note**: This is the markdown representation of Mapping.xlsx.
> Export to Excel when distributing to non-technical stakeholders.

---

## Account Mappings

| Source Field | Source Type | Target Field | Target Type | Transformation Rule | DWL File | Notes |
|-------------|------------|-------------|------------|--------------------|-----------|----|
| `Id` | String(18) | `id` | String | Direct copy | `map-account-to-response.dwl` | Salesforce record ID |
| `Name` | String | `name` | String | Direct copy | `map-account-to-response.dwl` | `default ""` |
| `Type` | String | `type` | String | Direct copy | `map-account-to-response.dwl` | `default null` |
| `Industry` | String | `industry` | String | Direct copy | `map-account-to-response.dwl` | `default null` |
| `Phone` | String | `phone` | String | Direct copy (masked in logs) | `map-account-to-response.dwl` | **PII** — `mask-account-pii.dwl` masks for logging |
| `BillingCity` | String | `billingCity` | String | Direct copy | `map-account-to-response.dwl` | `default null` |
| `BillingCountry` | String | `billingCountry` | String | Direct copy | `map-account-to-response.dwl` | `default null` |
| `CreatedDate` | DateTime | `createdDate` | DateTime ISO 8601 | Direct copy | `map-account-to-response.dwl` | `default null` |
| `LastModifiedDate` | DateTime | `lastModifiedDate` | DateTime ISO 8601 | Direct copy | `map-account-to-response.dwl` | `default null` |
| `attributes.queryParams.pageSize` | String | `pagination.pageSize` | Integer | `as Number default 25` | `map-account-to-response.dwl` | Max 200 |
| `attributes.queryParams.page` | String | `pagination.page` | Integer | `as Number default 1` | `map-account-to-response.dwl` | 1-based |
| `vars.totalCount` | Integer | `pagination.totalRecords` | Integer | Direct copy | `map-account-to-response.dwl` | From COUNT() query |

---

## Opportunity Mappings

| Source Field | Source Type | Target Field | Target Type | Transformation Rule | DWL File | Notes |
|-------------|------------|-------------|------------|--------------------|-----------|----|
| `Id` | String(18) | `id` | String | Direct copy | `map-opportunity-to-response.dwl` | |
| `Name` | String | `name` | String | Direct copy | `map-opportunity-to-response.dwl` | `default ""` |
| `StageName` | String | `stageName` | String | Direct copy | `map-opportunity-to-response.dwl` | `default ""` |
| `Amount` | Decimal | `amount` | Decimal | Direct copy | `map-opportunity-to-response.dwl` | `default null` |
| `CloseDate` | Date | `closeDate` | Date ISO 8601 | Direct copy | `map-opportunity-to-response.dwl` | `default null` |
| `AccountId` | String(18) | `accountId` | String | Direct copy | `map-opportunity-to-response.dwl` | `default null` |
| `CreatedDate` | DateTime | `createdDate` | DateTime ISO 8601 | Direct copy | `map-opportunity-to-response.dwl` | `default null` |
| `LastModifiedDate` | DateTime | `lastModifiedDate` | DateTime ISO 8601 | Direct copy | `map-opportunity-to-response.dwl` | `default null` |

---

## Case Mappings

| Source Field | Source Type | Target Field | Target Type | Transformation Rule | DWL File | Notes |
|-------------|------------|-------------|------------|--------------------|-----------|----|
| `Id` | String(18) | `id` | String | Direct copy | `map-case-to-response.dwl` | |
| `CaseNumber` | String | `caseNumber` | String | Direct copy | `map-case-to-response.dwl` | Auto-generated |
| `Subject` | String | `subject` | String | Direct copy | `map-case-to-response.dwl` | `default null` |
| `Status` | String | `status` | String | Direct copy | `map-case-to-response.dwl` | `default ""` |
| `Priority` | String | `priority` | String | Direct copy | `map-case-to-response.dwl` | `default ""` |
| `AccountId` | String(18) | `accountId` | String | Direct copy | `map-case-to-response.dwl` | `default null` |
| `ContactId` | String(18) | `contactId` | String | Direct copy | `map-case-to-response.dwl` | `default null` |
| `CreatedDate` | DateTime | `createdDate` | DateTime ISO 8601 | Direct copy | `map-case-to-response.dwl` | `default null` |
| `LastModifiedDate` | DateTime | `lastModifiedDate` | DateTime ISO 8601 | Direct copy | `map-case-to-response.dwl` | `default null` |

---

## Health Check Response Mapping

| Response Field | Source | Type | Notes |
|---------------|--------|------|-------|
| `status` | Runtime evaluation — Salesforce query result | String (UP \| DEGRADED) | `"UP"` if `SELECT Id FROM Organization LIMIT 1` returns a record; `"DEGRADED"` otherwise |
| `salesforce` | Runtime evaluation — same Salesforce query | String (UP \| DOWN) | Mirrors `status` for the Salesforce dependency |
| `error` | `error.description` (on-error-continue) | String | Present only when `status = "DEGRADED"`; sanitised error message, no stack traces |
| `timestamp` | `now()` | DateTime ISO 8601 | Generated at health evaluation time |

---

## Query Parameter → SOQL Clause Mappings

| Query Param | Object | SOQL Clause | Notes |
|------------|--------|-------------|-------|
| `name` | Account, Opportunity | `Name LIKE '%value%'` | Case-insensitive |
| `name` | Case | `(Subject LIKE '%v%' OR CaseNumber LIKE '%v%')` | OR logic |
| `createdDateFrom` | All | `CreatedDate >= YYYY-MM-DDT00:00:00Z` | Start of day UTC |
| `createdDateTo` | All | `CreatedDate <= YYYY-MM-DDT23:59:59Z` | End of day UTC |
| `sortBy=name` | Account, Opp | `ORDER BY Name` | |
| `sortBy=name` | Case | `ORDER BY Subject` | Subject used for Case sort |
| `sortBy=createdDate` | All | `ORDER BY CreatedDate` | Default sort field |
| `sortOrder=asc` | All | `ASC` | |
| `sortOrder=desc` | All | `DESC` | Default |
| `pageSize` | All | `LIMIT N` | Default 25, max 200 |
| `page` | All | `OFFSET (page-1)*pageSize` | 1-based |