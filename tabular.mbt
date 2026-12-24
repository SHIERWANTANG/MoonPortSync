///|
/// Convert one UTF-8 text to JSON. Keep spreadsheet cells as strings so that
/// identifiers, empty fields and decimal spellings survive a round trip.
///
/// ```mbt check
/// test {
///   let rows = @moonportsync.read_data("id,qty\n001,12", "csv")
///   json_inspect(rows, content=[{ "id": "001", "qty": "12" }])
/// }
/// ```
pub fn read_data(text : String, format : String) -> Json raise {
  let text = text
    .strip_prefix("\u{FEFF}")
    .map(s => s.to_owned())
    .unwrap_or(text)
  match format {
    "json" => parse_json(text)
    "csv" => delimited(text, ',')
    "tsv" => delimited(text, '\t')
    "jsonl" | "ndjson" => {
      let records : Array[Json] = []
      for i, line in text.split("\n").to_array() {
        if !line.trim().is_empty() {
          let item = parse_json(line.to_owned()) catch {
            err => raise Invalid("Line \{i+1}: " + err.to_string())
          }
          records.push(item)
        }
      }
      Json::array(records)
    }
    _ => raise Invalid("Unknown format: " + format)
  }
}

///|
/// A quote may only open at the start of a cell. Preserve embedded newlines
/// and doubled quotes, and reject malformed input instead of shifting columns.
fn delimited(text : String, separator : Char) -> Json raise {
  let rows : Array[Json] = []
  let headers : Array[String] = []
  let cells : Array[String] = []
  let cell = StringBuilder()
  fn record_label() -> String {
    if headers.is_empty() {
      "表头"
    } else {
      "第 \{rows.length()+1} 条记录"
    }
  }
  fn end_cell() {
    cells.push(cell.to_string())
    cell.reset()
  }
  fn end_row() -> Unit raise {
    end_cell()
    if headers.is_empty() {
      let seen : Map[String, Bool] = Map([])
      for key in cells {
        if key.trim().is_empty() || seen.contains(key) {
          raise Invalid(
            "表头为空或重复，无效列名 " +
            Json::string(key).stringify(),
          )
        }
        seen[key] = true
        headers.push(key)
      }
    } else {
      if cells.length() != headers.length() {
        raise Invalid(
          record_label() +
          "有 \{cells.length()} 列，应为 \{headers.length()} 列",
        )
      }
      let record : Map[String, Json] = Map([])
      for j, key in headers {
        record[key] = Json::string(cells[j])
      }
      rows.push(Json::object(record))
    }
    cells.clear()
  }
  let mut quoted = false
  let mut closed = false
  let mut started = false
  let mut cr = false
  for c in text {
    if cr && c == '\n' {
      cr = false
      continue
    }
    cr = false
    if quoted {
      if c == '"' {
        quoted = false
        closed = true
      } else {
        cell.write_char(c)
      }
    } else if c == separator {
      end_cell()
      started = false
      closed = false
    } else if c == '\r' || c == '\n' {
      cr = c == '\r'
      if started || !cells.is_empty() {
        end_row()
      }
      started = false
      closed = false
    } else if c == '"' && (!started || closed) {
      if closed {
        cell.write_char('"')
      }
      started = true
      quoted = true
      closed = false
    } else if c == '"' || closed {
      raise Invalid(record_label() + "的引号位置不正确")
    } else {
      started = true
      cell.write_char(c)
    }
  }
  if quoted {
    raise Invalid(record_label() + "存在未闭合的引号")
  }
  if started || !cells.is_empty() {
    end_row()
  }
  if headers.is_empty() {
    raise Invalid("表格中缺少表头")
  }
  Json::array(rows)
}
