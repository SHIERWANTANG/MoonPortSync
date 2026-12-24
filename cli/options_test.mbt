///|
test "parse full command" {
  let opts = @cli.parse_args([
    "--config", "fixture.json", "--format", "json", "--output", "report.json", "--fail-on-review",
  ])
  assert_eq(opts.config, Some("fixture.json"))
  assert_eq(opts.format, "json")
  assert_true(opts.fail_on_review)
  assert_true(
    @cli.parse_args(["--config", "fixture.json", "--init-local"]).init_local,
  )
}

///|
test "help needs no config" {
  assert_true(
    @cli.usage().contains("result.json>]\n       moon run cmd/main -- --config"),
  )
  assert_true(@cli.parse_args(["--help"]).help)
  assert_true(@cli.parse_args(["--version"]).version)
  assert_true(@cli.usage().contains("--fail-on-review"))
}

///|
test "direct comparison accepts repeated rules, distinct outputs and one exit policy" {
  let opts = @cli.parse_args([
    "--old", "a.csv", "--new", "b.csv", "--key", "/id", "--ignore", "/date", "--ignore",
    "/items/*/clock", "--format", "patch", "--fail-on-risk",
  ])
  assert_eq(opts.old_file, Some("a.csv"))
  assert_eq(opts.key, "/id")
  assert_eq(opts.ignore_paths, ["/date", "/items/*/clock"])
  assert_true(opts.fail_on_risk)
  for
    args in [
      ["--old", "a"],
      ["--config", "c", "--old", "a", "--new", "b"],
      ["--old", "a", "--new", "b", "--init-local"],
      ["--old", "a", "--new", "b", "--fail-on-review", "--fail-on-risk"],
      ["--config", "c", "--key", "/id"],
      ["--config", "c", "--format", "undo"],
    ] {
    try @cli.parse_args(args) catch {
      _ => ()
    } noraise {
      _ => fail("accepted invalid mode")
    }
  }
}

///|
test "invalid flags fail explicitly" {
  for
    args in [
      [],
      ["--config"],
      ["--bogus"],
      ["--config", "a", "--format", "xml"],
      ["--config", "a", "--config", "b"],
    ] {
    try @cli.parse_args(args) catch {
      _ => ()
    } noraise {
      _ => fail("expected invalid options")
    }
  }
}
