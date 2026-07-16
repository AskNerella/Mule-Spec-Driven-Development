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

var sortField = if (sortByParam == "name") "Name" else "CreatedDate"
var sortOrder = if (sortOrdParam == "asc") "ASC" else "DESC"

var whereClause = do {
  var parts = [
    if (nameFilter != null) "Name LIKE '%" ++ nameFilter ++ "%'" else null,
    if (fromDate != null)   "CreatedDate >= " ++ fromDate ++ "T00:00:00Z" else null,
    if (toDate != null)     "CreatedDate <= " ++ toDate ++ "T23:59:59Z" else null
  ] filter ($ != null)
  ---
  if (sizeOf(parts) > 0) " WHERE " ++ (parts joinBy " AND ")
  else ""
}

---
"SELECT Id, Name, Type, Industry, Phone, BillingCity, BillingCountry, CreatedDate, LastModifiedDate FROM Account"
++ whereClause
++ " ORDER BY " ++ sortField ++ " " ++ sortOrder
++ " LIMIT " ++ pageSizeVal
++ " OFFSET " ++ offsetVal