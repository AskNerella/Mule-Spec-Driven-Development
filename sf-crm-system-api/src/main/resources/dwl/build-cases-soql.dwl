%dw 2.0
output text/plain

var nameFilter   = attributes.queryParams.name default null
var fromDate     = attributes.queryParams.createdDateFrom default null
var toDate       = attributes.queryParams.createdDateTo default null
var sortByParam  = attributes.queryParams.sortBy default "createdDate"
var sortOrdParam = attributes.queryParams.sortOrder default "desc"
var pageSizeVal  = (attributes.queryParams.pageSize default "25") as Number
var pageVal      = (attributes.queryParams.page default "1") as Number
var offsetVal    = (pageVal - 1) * pageSizeVal

// Case: sortBy=name resolves to Subject field
var sortField = if (sortByParam == "name") "Subject" else "CreatedDate"
var sortOrder = if (sortOrdParam == "asc") "ASC" else "DESC"

// Case name filter: OR logic — matches Subject OR CaseNumber
var whereClause = do {
  var nameCondition = if (nameFilter != null)
    "(Subject LIKE '%" ++ nameFilter ++ "%' OR CaseNumber LIKE '%" ++ nameFilter ++ "%')"
    else null
  var parts = [
    nameCondition,
    if (fromDate != null) "CreatedDate >= " ++ fromDate ++ "T00:00:00Z" else null,
    if (toDate != null)   "CreatedDate <= " ++ toDate ++ "T23:59:59Z" else null
  ] filter ($ != null)
  ---
  if (sizeOf(parts) > 0) " WHERE " ++ (parts joinBy " AND ")
  else ""
}

---
"SELECT Id, CaseNumber, Subject, Status, Priority, AccountId, ContactId, CreatedDate, LastModifiedDate FROM Case"
++ whereClause
++ " ORDER BY " ++ sortField ++ " " ++ sortOrder
++ " LIMIT " ++ pageSizeVal
++ " OFFSET " ++ offsetVal