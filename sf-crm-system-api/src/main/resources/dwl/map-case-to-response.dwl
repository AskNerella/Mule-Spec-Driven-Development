%dw 2.0
output application/json

var pageSizeVal  = (attributes.queryParams.pageSize default "25") as Number
var pageVal      = (attributes.queryParams.page default "1") as Number
var totalRecords = vars.totalCount default 0
var totalPages   = ceil(totalRecords / pageSizeVal) as Number

---
{
  data: payload map (record) -> {
    id:               record.Id default "",
    caseNumber:       record.CaseNumber default "",
    subject:          record.Subject default null,
    status:           record.Status default "",
    priority:         record.Priority default "",
    accountId:        record.AccountId default null,
    contactId:        record.ContactId default null,
    createdDate:      record.CreatedDate default null,
    lastModifiedDate: record.LastModifiedDate default null
  },
  pagination: {
    totalRecords:    totalRecords,
    pageSize:        pageSizeVal,
    page:            pageVal,
    totalPages:      totalPages,
    hasNextPage:     pageVal < totalPages,
    hasPreviousPage: pageVal > 1
  }
}