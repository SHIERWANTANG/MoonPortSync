///|
fn field(value : Json, key : String) -> Json? {
  match value {
    Object(obj) => obj.get(key)
    _ => None
  }
}

///|
fn required_string(value : Json, key : String) -> String raise {
  match field(value, key) {
    Some(String(s)) if s != "" => s
    _ => raise Invalid("Expected nonempty string: " + key)
  }
}

///|
fn optional_string(value : Json, key : String) -> String? raise {
  match field(value, key) {
    None => None
    Some(String(s)) if s != "" => Some(s)
    _ => raise Invalid("Expected nonempty string: " + key)
  }
}

///|
fn string_list(
  value : Json,
  key : String,
  default : Array[String],
) -> Array[String] raise {
  match field(value, key) {
    None => default
    Some(Array(items)) =>
      items.map(item => {
        match item {
          String(s) => {
            if s != "$key" && s != "$group_key" && s != "$file" {
              ignore(pointer_tokens(s))
            }
            s
          }
          _ => raise Invalid("Expected JSON Pointer strings in " + key)
        }
      })
    _ => raise Invalid("Expected array: " + key)
  }
}

///|
fn check_keys(
  value : Json,
  allowed : Array[String],
  context : String,
) -> Unit raise {
  guard value is Object(obj) else {
    raise Invalid(context + " must be an object")
  }
  for key, _ in obj {
    if !allowed.contains(key) {
      raise Invalid(context + ": unknown key " + key)
    }
  }
}

///|
fn source(value : Json, key : String) -> Source raise {
  guard field(value, key) is Some(s) else {
    raise Invalid("Missing source: " + key)
  }
  check_keys(s, ["file", "version"], key)
  { file: required_string(s, "file"), version: required_string(s, "version"), }
}

///|
/// Parse a strict versioned comparison configuration. Unknown keys are errors.
pub fn parse_config(text : String) -> Config raise {
  let value = parse_json(text)
  check_keys(value, ["name", "old", "new", "local", "extract"], "config")
  guard field(value, "extract") is Some(e) else {
    raise Invalid("Missing extract configuration")
  }
  check_keys(
    e,
    ["groups", "cases", "group_id", "id", "group_input", "input", "expected"],
    "extract",
  )
  let groups = match field(e, "groups") {
    None => ""
    Some(String(s)) => s
    _ => raise Invalid("groups must be a selector string")
  }
  let cases = match field(e, "cases") {
    Some(String(s)) => s
    _ => raise Invalid("cases must be a selector string")
  }
  ignore(pointer_tokens(groups))
  ignore(pointer_tokens(cases))
  let extract : Extractor = {
    groups,
    cases,
    group_id: string_list(e, "group_id", []),
    id: string_list(e, "id", ["/id"]),
    group_input: string_list(e, "group_input", []),
    input: string_list(e, "input", ["/input"]),
    expected: string_list(e, "expected", ["/expected"]),
  }
  if extract.id.is_empty() && extract.group_id.is_empty() {
    raise Invalid("At least one ID field is required")
  }
  if extract.expected.is_empty() ||
    (extract.input.is_empty() && extract.group_input.is_empty()) {
    raise Invalid("Input and expected fields must not be empty")
  }
  {
    name: required_string(value, "name"),
    old: source(value, "old"),
    new: source(value, "new"),
    mapping_file: optional_string(value, "local"),
    extract,
  }
}

///|
fn parse_locals(text : String) -> Array[LocalRecord] raise {
  guard parse_json(text) is Array(items) else {
    raise Invalid("Local mapping must be an array")
  }
  items.map(value => {
    check_keys(
      value,
      [
        "id", "location", "reviewed_version", "expected", "skip_reason", "status",
        "input", "content",
      ],
      "local record",
    )
    let id = match field(value, "id") {
      Some(String(s)) if s != "" => canonical(Json::array([Json::string(s)]))
      Some(Array(parts)) if !parts.is_empty() => {
        for part in parts {
          if part is String("") {
            raise Invalid("Local ID strings must not be empty")
          }
        }
        canonical(Json::array(parts))
      }
      _ =>
        raise Invalid(
          "Local id must be a nonempty string or an array of identity values",
        )
    }
    let location = optional_string(value, "location")
    let skip_reason = optional_string(value, "skip_reason")
    let status = optional_string(value, "status")
    if status is Some(s) &&
      !["pending", "ported", "skipped", "removed"].contains(s) {
      raise Invalid("Unknown local status: " + s)
    }
    if status == Some("skipped") && skip_reason is None {
      raise Invalid("Skipped record requires skip_reason")
    }
    if (status == Some("ported") || status == Some("removed")) &&
      skip_reason is Some(_) {
      raise Invalid("Ported/removed record cannot also have skip_reason")
    }
    if status == Some("ported") && location is None {
      raise Invalid("Ported record requires location")
    }
    if location is None &&
      skip_reason is None &&
      status != Some("pending") &&
      status != Some("removed") {
      raise Invalid("Local record needs location or skip_reason")
    }
    {
      id,
      location,
      skip_reason,
      status,
      input: field(value, "input"),
      content: field(value, "content"),
      reviewed_version: optional_string(value, "reviewed_version"),
      expected: field(value, "expected"),
    }
  })
}
