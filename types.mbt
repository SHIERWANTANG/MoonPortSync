///|
pub(all) suberror SyncError {
  Invalid(String)
}

///|
pub impl Show for SyncError with fn output(self, logger) {
  let Invalid(message) = self
  logger.write_string(message)
}

///|
#derive(ToJson)
pub(all) struct Source {
  file : String
  version : String
}

///|
#derive(ToJson)
pub(all) struct Extractor {
  groups : String
  cases : String
  group_id : Array[String]
  id : Array[String]
  group_input : Array[String]
  input : Array[String]
  expected : Array[String]
}

///|
#derive(ToJson)
pub(all) struct Config {
  name : String
  old : Source
  new : Source
  mapping_file : String?
  extract : Extractor
}

///|
#derive(ToJson)
pub(all) struct Case {
  id : String
  input : Json
  expected : Json
  location : String
}

///|
#derive(ToJson)
pub(all) struct LocalRecord {
  id : String
  location : String?
  reviewed_version : String?
  expected : Json?
  skip_reason : String?
}

///|
#derive(ToJson)
pub(all) struct Diagnostic {
  code : String
  message : String
  locations : Array[String]
}

///|
#derive(ToJson)
pub(all) struct Change {
  id : String
  kind : String
  old : Case?
  new : Case?
  mapping : LocalRecord?
  local_status : String
}

///|
#derive(ToJson)
pub(all) struct Report {
  schema_version : String
  name : String
  old : Source
  new : Source
  old_count : Int32
  new_count : Int32
  unchanged : Int32
  changes : Array[Change]
  diagnostics : Array[Diagnostic]
}

///|
/// True when the report contains changes or unresolved evidence.
pub fn Report::needs_review(self : Report) -> Bool {
  !self.changes.is_empty() || !self.diagnostics.is_empty()
}
