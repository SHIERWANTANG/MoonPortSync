///|
/// Only an ASCII minus followed by plain decimal digits (with an optional
/// nonempty fraction) is exempt. Never trim spaces or accept expressions.
fn negative_decimal(text : String) -> Bool {
  if !text.has_prefix("-") {
    return false
  }
  let mut fraction = false
  let mut digit = false
  for c in text[1:] {
    if c >= '0' && c <= '9' {
      digit = true
    } else if c == '.' && digit && !fraction {
      fraction = true
      digit = false
    } else {
      return false
    }
  }
  digit
}

///|
/// Quoting alone does not prevent a spreadsheet from interpreting a formula.
/// Prefix suspicious text cells (also headers). Numeric JSON values are
/// emitted from the parser's validated number lexeme.
fn csv_text(text : String) -> String {
  let stripped = text.trim_start()
  let protect = ["=", "+", "-", "@", "＝", "＋", "－", "＠"].any(s => {
      stripped.has_prefix(s)
    }) ||
    text.has_prefix("\t") ||
    text.has_prefix("\r") ||
    text.has_prefix("\n")
  let prefix = if protect && !negative_decimal(text) { "\"'" } else { "\"" }
  prefix + text.replace_all(old="\"", new="\"\"") + "\""
}

///|
fn merged_csv(merged : Json, key : String) -> String raise {
  guard merged is Array(records) else {
    raise Invalid("CSV 导出需要顶层记录数组")
  }
  let headers : Map[String, Bool] = Map([])
  for record in records {
    guard record is Object(fields) else {
      raise Invalid("CSV 每行需要一个对象，请改用 JSON 导出")
    }
    for name, value in fields {
      if value is Array(_) || value is Object(_) || name.trim().is_empty() {
        raise Invalid(
          "CSV 不支持嵌套值或空列名，请使用 JSON 导出",
        )
      }
      headers[name] = true
    }
  }
  if headers.is_empty() {
    raise Invalid("没有可导出的表头，请使用 JSON 导出空结果")
  }
  let mut columns = headers.keys().to_array()
  if pointer_tokens(key) is [single] && headers.contains(single) {
    columns = columns.filter(k => k != single)
    columns.insert(0, single)
  }
  let out = StringBuilder()
  out.write_string("\u{FEFF}" + columns.map(csv_text).join(",") + "\r\n")
  for record in records {
    let cells = columns.map(k => {
      match field(record, k) {
        None => ""
        Some(String(s)) => csv_text(s)
        Some(v) => v.stringify()
      }
    })
    out.write_string(cells.join(",") + "\r\n")
  }
  out.to_string()
}
