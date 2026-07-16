%dw 2.0
output application/json

var pageSizeVal    = (attributes.queryParams.pageSize default "25") as Number
var pageVal        = (attributes.queryParams.page default "1") as Number
var totalRecords   = vars.totalCount default 0
var totalPages     = ceil(totalRecords / pageSizeVal) as Number

---
{
  data: payload map (record) -> {
    id:               record.Id default "",
    name:             record.Name default "",
    'type':           record.Type default null,
    industry:         record.Industry default null,
    phone:            record.Phone default null,
    billingCity:      record.BillingCity default null,
    billingCountry:   record.BillingCountry default null,
    createdDate:      record.CreatedDate default null,
    lastModifiedDate: record.LastModifiedDate default null
  },
  pagination: {
    totalRecords:   totalRecords,
    pageSize:       pageSizeVal,
    page:           pageVal,
    totalPages:     totalPages,
    hasNextPage:    pageVal < totalPages,
    hasPreviousPage: pageVal > 1
  }
}