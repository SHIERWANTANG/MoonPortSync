///|
/// Create pending records from the new snapshot. Prefilled values are evidence
/// to check, not an acknowledgement; no reviewed version or location is invented.
pub fn local_template(
  files : Array[SnapshotFile],
  config_text : String,
) -> String raise {
  let config = parse_config(config_text)
  let diagnostics : Array[Diagnostic] = []
  let snapshot = extract_bundle(files, config.new, config.extract, diagnostics)
  if !diagnostics.is_empty() {
    raise Invalid(
      "Cannot initialize an incomplete or ambiguous mapping; resolve extraction diagnostics first: " +
      diagnostics[0].message,
    )
  }
  let ids = snapshot.cases.keys().to_array()
  ids.sort_by(lexical_compare)
  let records : Array[Json] = []
  for id in ids {
    let c = snapshot.cases[id]
    records.push(
      Json::object({
        "id": readable_id(id),
        "status": Json::string("pending"),
        "input": c.input,
        "expected": c.expected,
        "content": c.content,
      }),
    )
  }
  Json::array(records).stringify(indent=2) + "\n"
}
