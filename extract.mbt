///|
priv struct Snapshot {
  cases : Map[String, Case]
  contents : Map[String, String]
  blocked : Map[String, Bool]
  incomplete : Bool
  count : Int32
}

///|
fn selected_field(
  node : Selected,
  group : Selected,
  file : String,
  path : String,
) -> Json? raise {
  match path {
    "$key" => node.key.map(Json::string)
    "$group_key" => group.key.map(Json::string)
    "$file" => Some(Json::string(file))
    _ => at_pointer(node.value, path)
  }
}

///|
fn identity(
  group : Selected,
  item : Selected,
  file : String,
  extractor : Extractor,
) -> String raise {
  let parts : Array[Json] = []
  for (value, paths) in [(group, extractor.group_id), (item, extractor.id)] {
    for path in paths {
      guard selected_field(value, group, file, path) is Some(part) else {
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
  value : Selected,
  group : Selected,
  file : String,
  paths : Array[String],
  require_all : Bool,
) -> Json raise {
  let fields : Map[String, Json] = Map([])
  for path in paths {
    match selected_field(value, group, file, path) {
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
  file~ : String = "",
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
  let diagnostic_start = diagnostics.length()
  for
    group in select(document, extractor.groups, source.file + "#", diagnostics) {
    for
      item in select(
        group.value,
        extractor.cases,
        group.location,
        diagnostics,
        key=group.key,
      ) {
      let location = item.location
      count += 1
      let id = identity(group, item, file, extractor) catch {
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
      contents[id] = canonical(item.value)
      try {
        let input = if extractor.group_input.is_empty() {
          projection(item, group, file, extractor.input, true)
        } else {
          let fields : Map[String, Json] = {
            "group": projection(group, group, file, extractor.group_input, true),
          }
          if !extractor.input.is_empty() {
            fields["case"] = projection(
              item,
              group,
              file,
              extractor.input,
              true,
            )
          }
          Json::object(fields)
        }
        let expected = projection(item, group, file, extractor.expected, false)
        cases[id] = { id, input, expected, location, content: item.value, }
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
  if diagnostics[diagnostic_start:].any(d => d.code == "selector_missing") {
    incomplete = true
  }
  { cases, contents, blocked, incomplete, count, }
}

///|
fn extract_bundle(
  files : Array[SnapshotFile],
  source : Source,
  extractor : Extractor,
  diagnostics : Array[Diagnostic],
) -> Snapshot raise {
  let cases : Map[String, Case] = Map([])
  let contents : Map[String, String] = Map([])
  let blocked : Map[String, Bool] = Map([])
  let names : Map[String, Bool] = Map([])
  let sorted = files.copy()
  sorted.sort_by((a, b) => lexical_compare(a.name, b.name))
  let mut incomplete = false
  let mut count = 0
  for file in sorted {
    if names.contains(file.name) {
      raise Invalid("Duplicate snapshot file: " + file.name)
    }
    names[file.name] = true
    let source_file : Source = {
      file: if file.name == "" {
        source.file
      } else {
        source.file + "/" + file.name
      },
      version: source.version,
    }
    let snapshot = extract_snapshot(
      file.text,
      source_file,
      extractor,
      diagnostics,
      file=file.name,
    )
    incomplete = incomplete || snapshot.incomplete
    count += snapshot.count
    for id, _ in snapshot.blocked {
      blocked[id] = true
    }
    let ids = snapshot.cases.keys().to_array()
    ids.sort_by(lexical_compare)
    for id in ids {
      let c = snapshot.cases[id]
      if cases.get(id) is Some(previous) {
        blocked[id] = true
        diagnostics.push({
          code: "duplicate_id",
          message: "ID appears in multiple files: " + id,
          locations: [previous.location, c.location],
        })
      } else {
        cases[id] = c
        contents[id] = snapshot.contents[id]
      }
    }
  }
  { cases, contents, blocked, incomplete, count, }
}
