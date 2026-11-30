///|
priv struct Snapshot {
  cases : Map[String, Case]
  contents : Map[String, String]
  blocked : Map[String, Bool]
  incomplete : Bool
  count : Int32
}

///|
fn identity(group : Json, item : Json, extractor : Extractor) -> String raise {
  let parts : Array[Json] = []
  for (value, paths) in [(group, extractor.group_id), (item, extractor.id)] {
    for path in paths {
      guard at_pointer(value, path) is Some(part) else {
        raise Invalid("Missing ID field at " + path)
      }
      if part is String("") {
        raise Invalid("Empty ID string at " + path)
      }
      parts.push(part)
    }
  }
  canonical(Json::array(parts))
}

///|
fn projection(
  value : Json,
  paths : Array[String],
  require_all : Bool,
) -> Json raise {
  let fields : Map[String, Json] = Map([])
  for path in paths {
    match at_pointer(value, path) {
      Some(v) => fields[path] = v
      None => if require_all { raise Invalid("Missing field " + path) }
    }
  }
  if fields.is_empty() {
    raise Invalid("No configured fields are present: " + paths.join(", "))
  }
  if paths.length() == 1 {
    fields[paths[0]]
  } else {
    Json::object(fields)
  }
}

///|
fn extract_snapshot(
  text : String,
  source : Source,
  extractor : Extractor,
  diagnostics : Array[Diagnostic],
) -> Snapshot raise {
  let document = parse_json(text) catch {
    err => raise Invalid(source.file + ": " + err.to_string())
  }
  let cases : Map[String, Case] = Map([])
  let contents : Map[String, String] = Map([])
  let locations : Map[String, Array[String]] = Map([])
  let blocked : Map[String, Bool] = Map([])
  let mut incomplete = false
  let mut count = 0
  for
    (group, group_location) in select(
      document,
      extractor.groups,
      source.file + "#",
    ) {
    for (item, location) in select(group, extractor.cases, group_location) {
      count += 1
      let id = identity(group, item, extractor) catch {
        err => {
          incomplete = true
          diagnostics.push({
            code: "missing_id",
            message: err.to_string(),
            locations: [location],
          })
          continue
        }
      }
      match locations.get(id) {
        Some(all) => all.push(location)
        None => locations[id] = [location]
      }
      contents[id] = canonical(item)
      try {
        let input = if extractor.group_input.is_empty() {
          projection(item, extractor.input, true)
        } else {
          let fields : Map[String, Json] = {
            "group": projection(group, extractor.group_input, true),
          }
          if !extractor.input.is_empty() {
            fields["case"] = projection(item, extractor.input, true)
          }
          Json::object(fields)
        }
        let expected = projection(item, extractor.expected, false)
        cases[id] = { id, input, expected, location, }
      } catch {
        err => {
          blocked[id] = true
          diagnostics.push({
            code: "invalid_case",
            message: id + ": " + err.to_string(),
            locations: [location],
          })
        }
      }
    }
  }
  let keys = locations.keys().to_array()
  keys.sort_by(lexical_compare)
  for id in keys {
    let all = locations[id]
    if all.length() > 1 {
      blocked[id] = true
      diagnostics.push({
        code: "duplicate_id",
        message: "Ambiguous ID " + id,
        locations: all,
      })
    }
  }
  { cases, contents, blocked, incomplete, count, }
}
