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
  output : String?
  format : String
  fail_on_review : Bool
  help : Bool
  version : Bool
}

///|
/// Parse CLI arguments excluding the executable name.
pub fn parse_args(args : Array[String]) -> Options raise {
  let values : Map[String, String] = Map([])
  let flags : Map[String, Bool] = Map([])
  let mut i = 0
  while i < args.length() {
    let arg = args[i]
    if values.contains(arg) || flags.contains(arg) {
      raise Usage("Duplicate option: " + arg)
    }
    match arg {
      "--help" | "-h" | "--version" | "--fail-on-review" => flags[arg] = true
      "--config" | "--output" | "--format" => {
        i += 1
        guard args.get(i) is Some(value) &&
          value != "" &&
          !value.has_prefix("--") else {
          raise Usage("Missing value for " + arg)
        }
        values[arg] = value
      }
      _ => raise Usage("Unknown argument: " + arg)
    }
    i += 1
  }
  let help = flags.contains("--help") || flags.contains("-h")
  let version = flags.contains("--version")
  if !help && !version && !values.contains("--config") {
    raise Usage("Required: --config <file>")
  }
  let format = values.get("--format").unwrap_or("markdown")
  if format != "markdown" && format != "json" {
    raise Usage("--format must be markdown or json")
  }
  {
    config: values.get("--config"),
    output: values.get("--output"),
    format,
    fail_on_review: flags.contains("--fail-on-review"),
    help,
    version,
  }
}

///|
pub fn usage() -> String {
  (
    #|MoonPortSync 0.1.0 — upstream test drift with evidence
    #|
    #|Usage: moon run cmd/main -- --config <file> [options]
    #|  --config <file>       JSON config; input paths are relative to this file
    #|  --output <file>       Write report (relative to current directory)
    #|  --format markdown    Markdown (default) or json
    #|  --fail-on-review     Exit 1 if changes or diagnostics need review
    #|  --help, -h           Show help
    #|  --version            Show version
    #|
    #|Exit: 0 completed; 1 review required; 2 input/config/I/O error.
  )
}
