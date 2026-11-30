///|
fn run(
  old : String,
  new : String,
  mapping~ : String = "[]",
) -> @moonportsync.Report raise {
  @moonportsync.compare_texts(
    old,
    new,
    mapping,
    (
      #|{"name":"test","old":{"file":"old.json","version":"v1"},"new":{"file":"new.json","version":"v2"},"extract":{"cases":"/*","id":["/id"],"input":["/input"],"expected":["/expected"]}}
    ),
  )
}

///|
test "same ID and input with changed expectation exposes stale local evidence" {
  let report = run(
    (
      #|[{"id":"date","input":"2026-2-9","expected":true}]
    ),
    (
      #|[{"id":"date","input":"2026-2-9","expected":false}]
    ),
    mapping=(
      #|[{"id":"date","location":"tests/date_test.mbt:9","reviewed_version":"v1","expected":true}]
    ),
  )
  assert_eq(report.changes.length(), 1)
  assert_eq(report.changes[0].kind, "expected_changed")
  assert_eq(report.changes[0].local_status, "stale_expectation")
  assert_true(report.to_markdown().contains("tests/date_test.mbt:9"))
  assert_true(report.to_markdown().contains("old.json#/0"))
  assert_true(report.to_markdown().contains("new.json#/0"))
}

///|
test "JSON whitespace and object order do not change behavior" {
  let report = run(
    (
      #|[{"id":"a","input":{"x":1,"y":2},"expected":{"ok":true,"n":1}}]
    ),
    (
      #|[ { "expected": {"n":1.0,"ok":true}, "input":{"y":2,"x":1}, "id":"a" } ]
    ),
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.unchanged, 1)
  assert_eq(report.diagnostics.length(), 0)
}

///|
test "array order, additions and removals are significant" {
  let report = run(
    (
      #|[{"id":"array","input":[1,2],"expected":true},{"id":"gone","input":0,"expected":0}]
    ),
    (
      #|[{"id":"array","input":[2,1],"expected":true},{"id":"added","input":0,"expected":0}]
    ),
  )
  assert_eq(report.changes.length(), 3)
  assert_eq(report.changes[0].kind, "added")
  assert_eq(report.changes[1].kind, "input_changed")
  assert_eq(report.changes[2].kind, "removed")
}

///|
test "changed skipped case requires a fresh decision" {
  let report = run(
    (
      #|[{"id":"skip","input":1,"expected":true}]
    ),
    (
      #|[{"id":"skip","input":2,"expected":false}]
    ),
    mapping=(
      #|[{"id":"skip","skip_reason":"unsupported precision","reviewed_version":"v1"}]
    ),
  )
  assert_eq(report.changes[0].kind, "input_and_expected_changed")
  assert_eq(report.changes[0].local_status, "skip_invalidated")
}

///|
test "name-only mapping cannot certify an expectation" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"id":"a","input":1,"expected":false}]
    ),
    mapping=(
      #|[{"id":"a","location":"a_test.mbt:1","reviewed_version":"v1"}]
    ),
  )
  assert_eq(report.changes[0].local_status, "expectation_unknown")
}

///|
test "duplicates block pairing and preserve all evidence" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":1},{"id":"a","input":2,"expected":2}]
    ),
    (
      #|[{"id":"a","input":1,"expected":2}]
    ),
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.diagnostics.length(), 1)
  assert_eq(report.diagnostics[0].code, "duplicate_id")
  assert_eq(report.diagnostics[0].locations.length(), 2)
  assert_true(report.needs_review())
}

///|
test "null expected is present; missing expected is a diagnostic" {
  let report = run(
    (
      #|[{"id":"a","input":null,"expected":null}]
    ),
    (
      #|[{"id":"a","input":null}]
    ),
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.diagnostics[0].code, "invalid_case")
}

///|
test "invalid JSON is an actionable error" {
  try run("not JSON", "[]") catch {
    _ => ()
  } noraise {
    _ => fail("invalid JSON must fail")
  }
}
