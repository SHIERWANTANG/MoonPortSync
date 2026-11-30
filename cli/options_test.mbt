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
  assert_true(@cli.parse_args(["--help"]).help)
  assert_true(@cli.parse_args(["--version"]).version)
  assert_true(@cli.usage().contains("--fail-on-review"))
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
