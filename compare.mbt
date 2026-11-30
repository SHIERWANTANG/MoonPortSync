///|
fn mapping_status(
  record : LocalRecord?,
  after : Case?,
  changed : Bool,
  new_version : String,
) -> String {
  guard record is Some(record) else { return "unmapped" }
  if record.status == Some("pending") {
    return "pending"
  }
  if record.status == Some("removed") {
    if after is None && record.reviewed_version == Some(new_version) {
      return "removal_confirmed"
    }
    return "removal_unreviewed"
  }
  if record.skip_reason is Some(_) {
    if after is Some(c) &&
      record.status == Some("skipped") &&
      record.reviewed_version == Some(new_version) &&
      record.input.map(canonical) == Some(canonical(c.input)) &&
      record.expected.map(canonical) == Some(canonical(c.expected)) &&
      record.content.map(canonical) == Some(canonical(c.content)) {
      return "skip_confirmed"
    }
    if changed {
      return "skip_invalidated"
    }
    return "skipped"
  }
  guard after is Some(after) else { return "removed_mapping" }
  guard record.expected is Some(expected) else { return "expectation_unknown" }
  if canonical(expected) != canonical(after.expected) {
    return "stale_expectation"
  }
  if record.reviewed_version != Some(new_version) {
    return "version_unreviewed"
  }
  if record.status == Some("ported") {
    if record.input.map(canonical) != Some(canonical(after.input)) {
      return "input_unreviewed"
    }
    return "ported_confirmed"
  }
  "record_matches"
}

///|
/// Compare two snapshots and explicit local evidence. No files are read here.
pub fn compare_texts(
  old_text : String,
  new_text : String,
  mapping_text : String,
  config_text : String,
) -> Report raise {
  compare_files(
    [{ name: "", text: old_text, }],
    [{ name: "", text: new_text, }],
    mapping_text,
    config_text,
  )
}

///|
/// Compare ordered-by-name bundles; member names must be unique within each side.
/// `$file` can be included in identity fields to scope IDs to relative filenames.
pub fn compare_files(
  old_files : Array[SnapshotFile],
  new_files : Array[SnapshotFile],
  mapping_text : String,
  config_text : String,
) -> Report raise {
  let config = parse_config(config_text)
  let diagnostics : Array[Diagnostic] = []
  let before = extract_bundle(
    old_files,
    config.old,
    config.extract,
    diagnostics,
  )
  let after = extract_bundle(new_files, config.new, config.extract, diagnostics)
  let mappings : Map[String, LocalRecord] = Map([])
  let duplicate_mappings : Map[String, Bool] = Map([])
  let mapping_locations : Map[String, Array[String]] = Map([])
  let records = parse_locals(mapping_text) catch {
    err =>
      raise Invalid(
        config.mapping_file.unwrap_or("local mapping") + ": " + err.to_string(),
      )
  }
  for i, record in records {
    let location = config.mapping_file.unwrap_or("local") + "#/" + i.to_string()
    if mappings.contains(record.id) {
      duplicate_mappings[record.id] = true
      mapping_locations[record.id].push(location)
    } else {
      mappings[record.id] = record
      mapping_locations[record.id] = [location]
    }
  }
  let duplicates = duplicate_mappings.keys().to_array()
  duplicates.sort_by(lexical_compare)
  for id in duplicates {
    diagnostics.push({
      code: "duplicate_mapping",
      message: "Conflicting local records: " + id,
      locations: mapping_locations[id],
    })
  }
  let union : Map[String, Bool] = Map([])
  for id, _ in before.cases {
    union[id] = true
  }
  for id, _ in after.cases {
    union[id] = true
  }
  let ids = union.keys().to_array()
  ids.sort_by(lexical_compare)
  let changes : Array[Change] = []
  let candidates : Array[Change] = []
  let mut unchanged = 0
  for id in ids {
    if before.blocked.contains(id) || after.blocked.contains(id) {
      continue
    }
    let old = before.cases.get(id)
    let new = after.cases.get(id)
    let kind = match (old, new) {
      (Some(a), Some(b)) => {
        let input_changed = canonical(a.input) != canonical(b.input)
        let expected_changed = canonical(a.expected) != canonical(b.expected)
        match (input_changed, expected_changed) {
          (true, true) => "input_and_expected_changed"
          (true, false) => "input_changed"
          (false, true) => "expected_changed"
          (false, false) => "unchanged"
        }
      }
      (None, Some(_)) =>
        if before.incomplete {
          "candidate_added"
        } else {
          "added"
        }
      (Some(_), None) =>
        if after.incomplete {
          "candidate_removed"
        } else {
          "removed"
        }
      (None, None) => continue
    }
    if kind == "candidate_added" || kind == "candidate_removed" {
      candidates.push({
        id,
        kind,
        old,
        new,
        mapping: None,
        local_status: "pairing_uncertain",
      })
      continue
    }
    let mapping = if duplicate_mappings.contains(id) {
      None
    } else {
      mappings.get(id)
    }
    if kind == "unchanged" {
      unchanged += 1
      if mapping is Some(record) {
        let status = mapping_status(mapping, new, false, config.new.version)
        if record.skip_reason is Some(reason) &&
          before.contents.get(id) != after.contents.get(id) &&
          status != "skip_confirmed" {
          diagnostics.push({
            code: "skip_content_changed",
            message: "Skipped case metadata changed: " +
            id +
            "; previous reason: " +
            reason,
            locations: [old.unwrap().location, new.unwrap().location],
          })
        }
        if status == "stale_expectation" {
          diagnostics.push({
            code: "local_mismatch",
            message: "Local expectation disagrees with unchanged upstream: " +
            id,
            locations: [record.location.unwrap_or("local")],
          })
        }
        if record.reviewed_version != Some(config.new.version) {
          diagnostics.push({
            code: "review_version",
            message: "Confirm local record against " +
            config.new.version +
            ": " +
            id,
            locations: [record.location.unwrap_or("local")],
          })
        }
        if status == "pending" ||
          status == "input_unreviewed" ||
          status == "removal_unreviewed" ||
          (record.status == Some("ported") && status == "expectation_unknown") ||
          (record.status == Some("skipped") && status != "skip_confirmed") {
          diagnostics.push({
            code: "local_unconfirmed",
            message: "Local state needs review: " + id + " (" + status + ")",
            locations: [record.location.unwrap_or("local")],
          })
        }
      }
    } else {
      changes.push({
        id,
        kind,
        old,
        new,
        mapping,
        local_status: if duplicate_mappings.contains(id) {
          "mapping_ambiguous"
        } else {
          mapping_status(mapping, new, true, config.new.version)
        },
      })
    }
  }
  let mapped_ids = mappings.keys().to_array()
  mapped_ids.sort_by(lexical_compare)
  for id in mapped_ids {
    if !before.cases.contains(id) &&
      !after.cases.contains(id) &&
      !before.blocked.contains(id) &&
      !after.blocked.contains(id) {
      diagnostics.push({
        code: "orphan_mapping",
        message: "Local record has no extracted upstream case: " + id,
        locations: [mappings[id].location.unwrap_or("local")],
      })
    }
  }
  {
    schema_version: "2",
    name: config.name,
    old: config.old,
    new: config.new,
    old_count: before.count,
    new_count: after.count,
    unchanged,
    changes,
    candidates,
    diagnostics,
  }
}
