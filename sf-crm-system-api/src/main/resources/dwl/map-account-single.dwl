%dw 2.0
output application/json

// Single Account record mapper — used by get-entity-by-id-sub-flow via ee:dynamic-evaluate
var record = payload[0]
---
{
  id:               record.Id default "",
  name:             record.Name default "",
  'type':           record.Type default null,
  industry:         record.Industry default null,
  phone:            record.Phone default null,
  billingCity:      record.BillingCity default null,
  billingCountry:   record.BillingCountry default null,
  createdDate:      record.CreatedDate default null,
  lastModifiedDate: record.LastModifiedDate default null
}