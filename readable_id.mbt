///|
/// Render the numbers in a canonical case ID as readable decimals for
/// templates and review forms. Do not use this representation as a map key.
///
/// ```mbt check
/// test {
///   assert_eq(@moonportsync.readable_id("[1e2,5e-3]").stringify(), "[100,0.005]")
/// }
/// ```
pub fn readable_id(id : String) -> Json raise {
  let parts = parse_json(id)
  guard parts is Array(_) else { raise Invalid("用例 ID 应为数组") }
  readable_numbers(parts)
}

///|
fn readable_numbers(value : Json) -> Json {
  match value {
    Array(values) => Json::array(values.map(readable_numbers))
    Object(values) => {
      let result : Map[String, Json] = Map([])
      for k, v in values {
        result[k] = readable_numbers(v)
      }
      Json::object(result)
    }
    Number(n, repr=Some(raw)) => {
      // Expand the exact coefficient, never the rounded Double. Bound the
      // number of added zeroes for values such as 1e500 or 1e-999999999.
      guard raw.split_once("e") is Some((coefficient, power)) else {
        return value
      }
      if coefficient.contains(".") || coefficient == "0" || coefficient == "-0" {
        return value
      }
      let exponent = @string.parse_int(power) catch { _ => return value }
      if exponent < -32 || exponent > 32 {
        return value
      }
      let sign = if coefficient.has_prefix("-") { "-" } else { "" }
      let digits = coefficient[sign.length():].to_owned()
      let point = digits.length() + exponent
      let text = if exponent >= 0 {
        digits + "0".repeat(exponent)
      } else if point <= 0 {
        "0." + "0".repeat(-point) + digits
      } else {
        digits[:point].to_owned() + "." + digits[point:].to_owned()
      }
      Json::number(n, repr=sign + text)
    }
    _ => value
  }
}
