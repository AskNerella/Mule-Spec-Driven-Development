%dw 2.0
output text/plain

// Shared detail query — vars.entitySelectFields and vars.entityObject drive the query
---
"SELECT " ++ vars.entitySelectFields ++
" FROM " ++ vars.entityObject ++
" WHERE Id = '" ++ attributes.uriParams.id ++ "'"