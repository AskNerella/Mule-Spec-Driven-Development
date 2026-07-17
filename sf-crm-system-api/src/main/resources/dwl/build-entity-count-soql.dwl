%dw 2.0
output text/plain

// Shared count query — driven by vars.entityObject and optional name/date filters
// vars.entityObject: "Account", "Opportunity", or "Case"
var nameFilter = attributes.queryParams.name default null
var fromDate   = attributes.queryParams.createdDateFrom default null
var toDate     = attributes.queryParams.createdDateTo default null

var nameCond = if (vars.entityObject == "Case" and nameFilter != null)
  "(Subject LIKE '%" ++ nameFilter ++ "%' OR CaseNumber LIKE '%" ++ nameFilter ++ "%')"
  else if (nameFilter != null) "Name LIKE '%" ++ nameFilter ++ "%'"
  else null

var parts = [
  nameCond,
  if (fromDate != null) "CreatedDate >= " ++ fromDate ++ "T00:00:00Z" else null,
  if (toDate != null)   "CreatedDate <= " ++ toDate   ++ "T23:59:59Z" else null
] filter ($ != null)

---
"SELECT COUNT() FROM " ++ vars.entityObject ++
  (if (sizeOf(parts) > 0) " WHERE " ++ (parts joinBy " AND ") else "")