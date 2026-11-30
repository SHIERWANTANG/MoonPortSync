///|
/// Deliberately permissive toy v1 parser used only to illustrate stale tests.
/// This is not a date-validation library.
pub fn accepts_legacy_date(value : String) -> Bool {
  let parts = value.split("-").to_array()
  if parts.length() != 3 {
    return false
  }
  if parts[0].length() != 2 && parts[0].length() != 4 {
    return false
  }
  let year = @string.parse_int(parts[0]) catch { _ => return false }
  let month = @string.parse_int(parts[1]) catch { _ => return false }
  let day = @string.parse_int(parts[2]) catch { _ => return false }
  year > 0 && month >= 1 && month <= 12 && day >= 1 && day <= 31
}
