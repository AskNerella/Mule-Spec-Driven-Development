# Salesforce CRM System API — All Events

> **P10 Documentation Standard**: MermaidJS sequence diagrams for every significant flow.

---

## GET /accounts — Retrieve Account List

```mermaid
sequenceDiagram
  autonumber
  participant Consumer
  participant SfCrmSystemAPI as SF CRM System API
  participant Salesforce

  Consumer->>SfCrmSystemAPI: GET /api/v1/accounts?name=Acme&sortBy=createdDate&sortOrder=desc
  Note over SfCrmSystemAPI: APIkit Router validates RAML contract
  SfCrmSystemAPI->>SfCrmSystemAPI: validate-date-range-sub-flow (if date params present)

  par Build data query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT accounts (LIMIT/OFFSET)
    Salesforce-->>SfCrmSystemAPI: SObject[] accounts
  and Build count query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT COUNT() accounts
    Salesforce-->>SfCrmSystemAPI: totalCount
  end

  SfCrmSystemAPI->>SfCrmSystemAPI: map-account-to-response.dwl (mask phone in logs)
  SfCrmSystemAPI-->>Consumer: 200 OK PaginatedAccounts + X-RateLimit headers

  alt Invalid query params
    Consumer->>SfCrmSystemAPI: GET /api/v1/accounts?sortBy=invalid
    SfCrmSystemAPI-->>Consumer: 400 Bad Request (APIKIT:BAD_REQUEST)
  end

  alt Salesforce unavailable
    SfCrmSystemAPI->>Salesforce: SOQL query
    Salesforce--xSfCrmSystemAPI: Connection error
    SfCrmSystemAPI-->>Consumer: 503 Service Unavailable
  end
```

---

## GET /accounts/{id} — Retrieve Single Account

```mermaid
sequenceDiagram
  autonumber
  participant Consumer
  participant SfCrmSystemAPI as SF CRM System API
  participant Salesforce

  Consumer->>SfCrmSystemAPI: GET /api/v1/accounts/0011000001AbCdEfG01
  SfCrmSystemAPI->>Salesforce: SOQL SELECT Account WHERE Id = '...'
  Salesforce-->>SfCrmSystemAPI: SObject[1] account

  alt Account found
    SfCrmSystemAPI->>SfCrmSystemAPI: Map single Account (phone masked in logs)
    SfCrmSystemAPI-->>Consumer: 200 OK Account
  else Account not found
    SfCrmSystemAPI-->>Consumer: 404 Not Found
  end
```

---

## GET /opportunities — Retrieve Opportunity List

```mermaid
sequenceDiagram
  autonumber
  participant Consumer
  participant SfCrmSystemAPI as SF CRM System API
  participant Salesforce

  Consumer->>SfCrmSystemAPI: GET /api/v1/opportunities?name=Renewal&sortBy=name
  Note over SfCrmSystemAPI: Validate date range if params present

  par Data query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT opportunities
    Salesforce-->>SfCrmSystemAPI: SObject[] opportunities
  and Count query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT COUNT() opportunities
    Salesforce-->>SfCrmSystemAPI: totalCount
  end

  SfCrmSystemAPI->>SfCrmSystemAPI: map-opportunity-to-response.dwl
  SfCrmSystemAPI-->>Consumer: 200 OK PaginatedOpportunities
```

---

## GET /cases — Retrieve Case List (Subject OR CaseNumber filter)

```mermaid
sequenceDiagram
  autonumber
  participant Consumer
  participant SfCrmSystemAPI as SF CRM System API
  participant Salesforce

  Consumer->>SfCrmSystemAPI: GET /api/v1/cases?name=00001
  Note over SfCrmSystemAPI: name filter matches Subject OR CaseNumber (OR logic)

  par Data query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT cases (Subject LIKE OR CaseNumber LIKE)
    Salesforce-->>SfCrmSystemAPI: SObject[] cases
  and Count query
    SfCrmSystemAPI->>Salesforce: SOQL SELECT COUNT() cases
    Salesforce-->>SfCrmSystemAPI: totalCount
  end

  SfCrmSystemAPI->>SfCrmSystemAPI: map-case-to-response.dwl
  SfCrmSystemAPI-->>Consumer: 200 OK PaginatedCases
```

---

## Health Architecture (P3 v1.5.0 — file separation)

```
health-listener-flow  (sf-crm-system-api.xml)
    ├── HTTP Listener: GET /api/v1/health
    └── flow-ref → get-health-flow (implementations/health.xml)
                       ├── sf:healthCheck (SELECT Id FROM Organization LIMIT 1)
                       ├── Build HealthResponse (UP)
                       └── on-error-continue → Build HealthResponse (DEGRADED)
```

---

## GET /api/v1/health — Health Check (Salesforce connectivity)

```mermaid
sequenceDiagram
  autonumber
  participant Monitor
  participant SfCrmSystemAPI as SF CRM System API
  participant Salesforce

  Monitor->>SfCrmSystemAPI: GET /api/v1/health
  SfCrmSystemAPI->>Salesforce: SELECT Id FROM Organization LIMIT 1
  alt Salesforce reachable
    Salesforce-->>SfCrmSystemAPI: result
    SfCrmSystemAPI-->>Monitor: 200 OK {status: UP, salesforce: UP}
  else Salesforce unreachable
    Salesforce--xSfCrmSystemAPI: error
    SfCrmSystemAPI-->>Monitor: 200 OK {status: DEGRADED, salesforce: DOWN}
  end
```
