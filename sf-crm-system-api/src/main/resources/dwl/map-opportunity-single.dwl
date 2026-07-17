%dw 2.0
output application/json

// Single Opportunity record mapper — used by get-entity-by-id-sub-flow via ee:dynamic-evaluate
var record = payload[0]
---
{
  id:               record.Id default "",
  name:             record.Name default "",
  stageName:        record.StageName default "",
  amount:           record.Amount default null,
  closeDate:        record.CloseDate default null,
  accountId:        record.AccountId default null,
  createdDate:      record.CreatedDate default null,
  lastModifiedDate: record.LastModifiedDate default null
}