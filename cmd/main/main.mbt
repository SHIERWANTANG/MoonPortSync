///|
fn execute(args : Array[String]) -> Int32 raise {
  let options = @cli.parse_args(args)
  if options.help {
    println(@cli.usage())
    return 0
  }
  if options.version {
    println("MoonPortSync 0.2.0")
    return 0
  }
  let config_path = options.config.unwrap()
  let config_text = read(config_path)
  let config = @sync.parse_config(config_text) catch {
    err => raise @sync.Invalid(config_path + ": " + err.to_string())
  }
  let old_path = resolve_input(config_path, config.old.file)
  let new_path = resolve_input(config_path, config.new.file)
  let protected_paths = [config_path, old_path, new_path]
  let old_files = read_snapshot(old_path, protected_paths)
  let new_files = read_snapshot(new_path, protected_paths)
  let mapping_text = match config.mapping_file {
    Some(path) => {
      let resolved = resolve_input(config_path, path)
      protected_paths.push(resolved)
      read(resolved)
    }
    None => "[]"
  }
  if options.output is Some(output) {
    if output_in_snapshot(output, old_path) ||
      output_in_snapshot(output, new_path) {
      raise @sync.Invalid(
        "Output would overwrite or contaminate a snapshot directory: " + output,
      )
    }
    for path in protected_paths {
      if same_file(output, path) {
        raise @sync.Invalid("Output would overwrite an input: " + path)
      }
    }
  }
  let report = @sync.compare_files(
    old_files, new_files, mapping_text, config_text,
  )
  let rendered = if options.init_local {
    @sync.local_template(new_files, config_text)
  } else if options.format == "json" {
    report.to_json_string()
  } else {
    report.to_markdown()
  }
  match options.output {
    Some(path) => {
      let error = write_utf8(path, rendered)
      if error != "" {
        raise @sync.Invalid(error)
      }
      stderr("Report written: " + path)
    }
    None => stdout(rendered)
  }
  if options.fail_on_review && report.needs_review() {
    1
  } else {
    0
  }
}

///|
fn main {
  let exit_code = execute(@env.args()[2:].to_owned()) catch {
    err => {
      stderr("MoonPortSync: " + err.to_string())
      2
    }
  }
  @env.exit(exit_code)
}
