///|
fn execute(args : Array[String]) -> Int32 raise {
  let options = @cli.parse_args(args)
  if options.help {
    println(@cli.usage())
    return 0
  }
  if options.version {
    println("MoonPortSync " + @cli.VERSION)
    return 0
  }
  let (rendered, should_fail) = if options.old_file is Some(base) &&
    options.patch_file is Some(patch) {
    if options.output is Some(output) &&
      (same_file(output, base) || same_file(output, patch)) {
      raise @sync.Invalid("Output would overwrite an input: " + output)
    }
    let updated = @sync.apply_data_patch(
      read_data_file(base),
      @sync.read_data(read(patch), "json"),
    )
    (updated.stringify(indent=2) + "\n", false)
  } else if options.old_file is Some(old) && options.new_file is Some(new) {
    if options.output is Some(output) &&
      (same_file(output, old) || same_file(output, new)) {
      raise @sync.Invalid("Output would overwrite an input: " + output)
    }
    let report = @sync.diff_data(
      read_data_file(old),
      read_data_file(new),
      key=options.key,
      ignore=options.ignore_paths,
    )
    let blocked = report.changes.any(c => {
      !c.ignored && (options.fail_on_review || (options.fail_on_risk && c.risk))
    })
    (report.render(options.format), blocked)
  } else {
    compare_tests(options)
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
  if should_fail {
    1
  } else {
    0
  }
}

///|
fn read_data_file(path : String) -> Json raise {
  let name = path.to_lower()
  let mut format = "json"
  for extension in ["jsonl", "ndjson", "csv", "tsv"] {
    if name.has_suffix("." + extension) {
      format = extension
      break
    }
  }
  @sync.read_data(read(path), format) catch {
    err => raise @sync.Invalid(path + ": " + err.to_string())
  }
}

///|
fn compare_tests(options : @cli.Options) -> (String, Bool) raise {
  let config_path = options.config.unwrap()
  let config_text = read(config_path)
  let config = @sync.parse_config(config_text) catch {
    err => raise @sync.Invalid(config_path + ": " + err.to_string())
  }
  let old_path = resolve_input(config_path, config.old.file)
  let new_path = resolve_input(config_path, config.new.file)
  let protected_paths = [config_path, old_path, new_path]
  let new_files = read_snapshot(new_path, protected_paths)
  let mapping_path = config.mapping_file.map(path => {
    resolve_input(config_path, path)
  })
  let (old_files, mapping_text) = if options.init_local {
    if mapping_path is Some(path) && path_exists(path) {
      protected_paths.push(path)
    }
    ([], "[]")
  } else {
    let old_files = read_snapshot(old_path, protected_paths)
    let mapping_text = match mapping_path {
      Some(path) => {
        protected_paths.push(path)
        read(path)
      }
      None => "[]"
    }
    (old_files, mapping_text)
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
  if options.init_local {
    (@sync.local_template(new_files, config_text), false)
  } else {
    let report = @sync.compare_files(
      old_files, new_files, mapping_text, config_text,
    )
    let text = if options.format == "json" {
      report.to_json_string()
    } else {
      report.to_markdown()
    }
    (text, options.fail_on_review && report.needs_review())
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
