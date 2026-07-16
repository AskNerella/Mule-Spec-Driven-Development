%dw 2.0
output application/json

fun maskPhone(phone: String | Null): String | Null =
  if (phone != null) "***-***-****" else null

---
payload ++ {
  phone: maskPhone(payload.phone default null)
}