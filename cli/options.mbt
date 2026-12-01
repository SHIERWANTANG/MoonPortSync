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
  init_local : Bool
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
      "--help" | "-h" | "--version" | "--fail-on-review" | "--init-local" =>
        flags[arg] = true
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
  if flags.contains("--init-local") && flags.contains("--fail-on-review") {
    raise Usage("--init-local cannot be combined with --fail-on-review")
  }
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
    init_local: flags.contains("--init-local"),
    help,
    version,
  }
}

///|
pub const VERSION : String = "0.2.1"

///|
pub fn usage() -> String {
  (
    $|MoonPortSync \{VERSION} — compare upstream JSON tests for a MoonBit port
    $|
    $|Usage: moon run cmd/main -- --config <file> [options]
    $|  --config <file>       JSON config; input paths are relative to this file
    $|  --output <file>       Write report (relative to current directory)
    $|  --format markdown    Markdown (default) or json
    $|  --init-local         Emit pending local records as JSON; refuses extraction diagnostics
    $|  --fail-on-review     Exit 1 if unresolved changes, candidates or diagnostics remain
    $|  --help, -h           Show help
    $|  --version            Show version
    $|
    $|Exit: 0 completed; 1 review required; 2 input/config/I/O error.
  )
}
