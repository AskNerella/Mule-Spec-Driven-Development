%dw 2.0
output application/json

// Single Case record mapper — used by get-entity-by-id-sub-flow via ee:dynamic-evaluate
var record = payload[0]
---
{
  id:               record.Id default "",
  caseNumber:       record.CaseNumber default "",
  subject:          record.Subject default null,
  status:           record.Status default "",
  priority:         record.Priority default "",
  accountId:        record.AccountId default null,
  contactId:        record.ContactId default null,
  createdDate:      record.CreatedDate default null,
  lastModifiedDate: record.LastModifiedDate default null
}