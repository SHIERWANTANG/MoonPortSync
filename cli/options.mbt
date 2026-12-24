///|
pub(all) suberror UsageError {
  Usage(String)
}

///|
pub impl Show for UsageError with fn output(self, logger) {
  let Usage(message) = self
  logger.write_string(message)
}

///|
pub(all) struct Options {
  config : String?
  old_file : String?
  new_file : String?
  patch_file : String?
  key : String
  ignore_paths : Array[String]
  fail_on_risk : Bool
  output : String?
  format : String
  fail_on_review : Bool
  init_local : Bool
  help : Bool
  version : Bool
}

///|
/// Parse CLI arguments excluding the executable name.
pub fn parse_args(args : Array[String]) -> Options raise {
  let values : Map[String, String] = Map([])
  let flags : Map[String, Bool] = Map([])
  let paths : Array[String] = []
  let mut i = 0
  while i < args.length() {
    let arg = args[i]
    if values.contains(arg) || flags.contains(arg) {
      raise Usage("Duplicate option: " + arg)
    }
    match arg {
      "--help"
      | "-h"
      | "--version"
      | "--fail-on-review"
      | "--init-local"
      | "--fail-on-risk" => flags[arg] = true
      "--config"
      | "--output"
      | "--format"
      | "--old"
      | "--new"
      | "--apply"
      | "--key"
      | "--ignore" => {
        i += 1
        guard args.get(i) is Some(value) &&
          value != "" &&
          !value.has_prefix("--") else {
          raise Usage("Missing value for " + arg)
        }
        if arg == "--ignore" {
          paths.push(value)
        } else {
          values[arg] = value
        }
      }
      _ => raise Usage("Unknown argument: " + arg)
    }
    i += 1
  }
  let help = flags.contains("--help") || flags.contains("-h")
  let version = flags.contains("--version")
  if flags.contains("--init-local") && flags.contains("--fail-on-review") {
    raise Usage("--init-local cannot be combined with --fail-on-review")
  }
  let data = values.contains("--old") || values.contains("--new")
  if values.contains("--apply") {
    if !values.contains("--old") ||
      values.contains("--new") ||
      values.contains("--key") ||
      values.contains("--config") ||
      values.contains("--format") ||
      !paths.is_empty() ||
      flags.contains("--init-local") ||
      flags.contains("--fail-on-review") ||
      flags.contains("--fail-on-risk") {
      raise Usage(
        "Use --old <source> --apply <patch.json> [--output <result.json>]",
      )
    }
  } else if data {
    if !values.contains("--old") ||
      !values.contains("--new") ||
      values.contains("--config") ||
      flags.contains("--init-local") {
      raise Usage(
        "Use --old and --new together without --config or --init-local",
      )
    }
  } else if values.contains("--key") ||
    !paths.is_empty() ||
    flags.contains("--fail-on-risk") {
    raise Usage("--key, --ignore and --fail-on-risk require --old and --new")
  } else if !help && !version && !values.contains("--config") {
    raise Usage("Required: --config <file> or --old <file> --new <file>")
  }
  if flags.contains("--fail-on-review") && flags.contains("--fail-on-risk") {
    raise Usage("Choose only one exit policy")
  }
  let format = values.get("--format").unwrap_or("markdown")
  if format != "markdown" &&
    format != "json" &&
    !(data && ["merged", "patch", "undo", "csv"].contains(format)) {
    raise Usage("Invalid --format for this comparison: " + format)
  }
  {
    config: values.get("--config"),
    old_file: values.get("--old"),
    new_file: values.get("--new"),
    patch_file: values.get("--apply"),
    key: values.get("--key").unwrap_or(""),
    ignore_paths: paths,
    fail_on_risk: flags.contains("--fail-on-risk"),
    output: values.get("--output"),
    format,
    fail_on_review: flags.contains("--fail-on-review"),
    init_local: flags.contains("--init-local"),
    help,
    version,
  }
}

///|
pub const VERSION : String = "0.3.1"

///|
pub fn usage() -> String {
  (
    $|MoonPortSync \{VERSION} — compare JSON, tabular data and upstream tests
    $|
    $|Usage: moon run cmd/main -- --old <file> --new <file> [options]
    $|       moon run cmd/main -- --old <file> --apply <patch.json> [--output <result.json>]
    $|       moon run cmd/main -- --config <file> [options]
    $|
    $|Options:
    $|  --old / --new         Baseline / candidate (.json, .jsonl, .ndjson, .csv or .tsv)
    $|  --apply <patch>       Apply add/remove/replace/test operations to a copy
    $|  --key /id             Align root records by unique key, e.g. /sku
    $|  --ignore /path        Ignore a path prefix (* matches one segment); repeatable
    $|  --fail-on-risk        Exit 1 on unignored removals or type changes
    $|  --config <file>       JSON config; input paths are relative to this file
    $|  --output <file>       Write report (relative to current directory)
    $|  --format markdown    Markdown (default), json, or with --old: merged, csv, patch, undo
    $|  --init-local         Emit pending local records as JSON; refuses extraction diagnostics
    $|  --fail-on-review     Exit 1 if unresolved changes, candidates or diagnostics remain
    $|  --help, -h           Show help
    $|  --version            Show version
    $|
    $|Exit: 0 completed; 1 review required; 2 input/config/I/O error.
  )
}
