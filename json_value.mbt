///|
/// Normalize JSON exactly: object order is ignored, array order is retained,
/// and decimal numbers are compared without conversion through IEEE-754.
///
/// ```mbt check
/// test {
///   assert_eq(
///     @moonportsync.canonical_json("{\"b\":1.0,\"a\":2}"),
///     "{\"a\":2e0,\"b\":1e0}",
///   )
/// }
/// ```
pub fn canonical_json(text : String) -> String raise {
  canonical(parse_json(text))
}

///|
fn parse_json(text : String) -> Json raise {
  @json.parse(text, reject_duplicate_keys=true, preserve_number_repr=true)
}

///|
fn decimal_key(raw : String) -> String {
  let parts = raw
    .replace_all(old="E", new="e")
    .split("e")
    .map(s => s.to_owned())
    .to_array()
  let mantissa = parts[0]
  let negative = mantissa.has_prefix("-")
  let unsigned = if negative { mantissa[1:].to_owned() } else { mantissa }
  let digits = unsigned.replace_all(old=".", new="")
  let fraction = match unsigned.split_once(".") {
    Some((_, tail)) => tail.length()
    None => 0
  }
  let mut exponent : @bigint.BigInt = 0
  if parts.get(1) is Some(exp) {
    for c in exp {
      if c >= '0' && c <= '9' {
        exponent = exponent * 10 + @bigint.BigInt::from_int(c.to_int() - 48)
      }
    }
    if exp.has_prefix("-") {
      exponent = -exponent
    }
  }
  let trimmed_start = digits.trim_start(chars="0").to_owned()
  if trimmed_start == "" {
    return "0"
  }
  let significant = trimmed_start.trim_end(chars="0").to_owned()
  exponent = exponent +
    @bigint.BigInt::from_int(
      trimmed_start.length() - significant.length() - fraction,
    )
  (if negative { "-" } else { "" }) + significant + "e" + exponent.to_string()
}

///|
fn canonical(value : Json) -> String {
  match value {
    Object(obj) => {
      let keys = obj.keys().to_array()
      keys.sort_by(lexical_compare)
      "{" +
      keys
      .map(k => Json::string(k).stringify() + ":" + canonical(obj[k]))
      .join(",") +
      "}"
    }
    Array(items) => "[" + items.map(canonical).join(",") + "]"
    Number(_, repr=Some(raw)) => decimal_key(raw)
    Number(n, repr=None) => decimal_key(n.to_string())
    _ => value.stringify()
  }
}

///|
fn pointer_escape(s : String) -> String {
  s.replace_all(old="~", new="~0").replace_all(old="/", new="~1")
}

///|
fn pointer_tokens(path : String) -> Array[String] raise {
  if path == "" {
    return []
  }
  if !path.has_prefix("/") {
    raise Invalid("JSON Pointer must start with '/': " + path)
  }
  let tokens : Array[String] = []
  for part in path[1:].split("/") {
    let token = part.to_owned()
    let mut i = 0
    while i < token.length() {
      if token[i] == '~' {
        if i + 1 >= token.length() ||
          (token[i + 1] != '0' && token[i + 1] != '1') {
          raise Invalid("Invalid JSON Pointer escape: " + path)
        }
        i += 1
      }
      i += 1
    }
    tokens.push(
      token.replace_all(old="~1", new="/").replace_all(old="~0", new="~"),
    )
  }
  tokens
}

///|
fn child(value : Json, token : String) -> Json? {
  match value {
    Object(obj) => obj.get(token)
    Array(items) => {
      if token == "" || (token.length() > 1 && token.has_prefix("0")) {
        return None
      }
      for c in token {
        if c < '0' || c > '9' {
          return None
        }
      }
      let index = @string.parse_int(token) catch { _ => return None }
      items.get(index)
    }
    _ => None
  }
}

///|
fn at_pointer(value : Json, path : String) -> Json? raise {
  let mut cursor = value
  for token in pointer_tokens(path) {
    match child(cursor, token) {
      Some(next) => cursor = next
      None => return None
    }
  }
  Some(cursor)
}

///|
priv struct Selected {
  value : Json
  location : String
  key : String?
}

///|
fn select(
  value : Json,
  selector : String,
  location : String,
  diagnostics : Array[Diagnostic],
  key~ : String? = None,
) -> Array[Selected] raise {
  let mut nodes : Array[Selected] = [{ value, location, key, }]
  for token in pointer_tokens(selector) {
    let next : Array[Selected] = []
    for selected in nodes {
      let node = selected.value
      let path = selected.location
      if token == "*" {
        match node {
          Array(items) =>
            for i, item in items {
              next.push({
                value: item,
                location: path + "/" + i.to_string(),
                key: None,
              })
            }
          Object(obj) => {
            let keys = obj.keys().to_array()
            keys.sort_by(lexical_compare)
            for key in keys {
              next.push({
                value: obj[key],
                location: path + "/" + pointer_escape(key),
                key: Some(key),
              })
            }
          }
          _ =>
            diagnostics.push({
              code: "selector_missing",
              message: "Selector wildcard requires an array/object",
              locations: [path],
            })
        }
      } else {
        guard child(node, token) is Some(item) else {
          diagnostics.push({
            code: "selector_missing",
            message: "Selector branch is missing: " + selector,
            locations: [path + "/" + pointer_escape(token)],
          })
          continue
        }
        let key = match node {
          Object(_) => Some(token)
          _ => None
        }
        next.push({
          value: item,
          location: path + "/" + pointer_escape(token),
          key,
        })
      }
    }
    nodes = next
  }
  nodes
}

///|
fn lexical_compare(a : String, b : String) -> Int32 {
  for i in 0..<a.length().min(b.length()) {
    if a[i] < b[i] {
      return -1
    }
    if a[i] > b[i] {
      return 1
    }
  }
  a.length() - b.length()
}
