///|
test "exact JSON numbers do not collapse adjacent large integers" {
  assert_true(
    @moonportsync.canonical_json("9007199254740992") !=
    @moonportsync.canonical_json("9007199254740993"),
  )
  assert_eq(
    @moonportsync.canonical_json("1.2300e+5"),
    @moonportsync.canonical_json("123000"),
  )
  assert_eq(@moonportsync.canonical_json("-0.000e-17"), "0")
  assert_eq(@moonportsync.canonical_json("0.0001"), "1e-4")
  assert_true(
    @moonportsync.canonical_json("1e-400") != @moonportsync.canonical_json("0"),
  )
  assert_true(
    @moonportsync.canonical_json("1e400") !=
    @moonportsync.canonical_json("2e400"),
  )
}

///|
test "duplicate object keys fail before evidence is lost" {
  try @moonportsync.canonical_json("{\"x\":1,\"x\":2}") catch {
    _ => ()
  } noraise {
    _ => fail("expected duplicate-key error")
  }
}

///|
test "typed identity does not collide numbers with strings" {
  let report = run(
    (
      #|[{"id":1,"input":0,"expected":1},{"id":"1","input":0,"expected":1}]
    ),
    (
      #|[{"id":1,"input":0,"expected":2},{"id":"1","input":0,"expected":1}]
    ),
  )
  assert_eq(report.changes.length(), 1)
  assert_eq(report.unchanged, 1)
  assert_eq(report.diagnostics.length(), 0)
}

///|
test "valid local null expectation can match new null" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"id":"a","input":1,"expected":null}]
    ),
    mapping=(
      #|[{"id":"a","location":"a.mbt:1","reviewed_version":"v2","expected":null}]
    ),
  )
  assert_eq(report.changes[0].local_status, "record_matches")
  assert_true(report.needs_review())
}

///|
test "duplicate local records never silently pick a winner" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"id":"a","input":1,"expected":false}]
    ),
    mapping=(
      #|[{"id":"a","location":"a.mbt:1","expected":true},{"id":"a","location":"a.mbt:2","expected":false}]
    ),
  )
  assert_eq(report.changes[0].local_status, "mapping_ambiguous")
  assert_true(report.changes[0].mapping is None)
  assert_eq(report.diagnostics[0].locations.length(), 2)
}

///|
test "missing identity makes apparent additions or removals uncertain" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"input":1,"expected":false}]
    ),
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.diagnostics.length(), 1)
  assert_eq(report.candidates.length(), 1)
  assert_eq(report.candidates[0].kind, "candidate_removed")
}

///|
test "orphan mappings and old review versions remain actionable" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    mapping=(
      #|[{"id":"a","location":"a.mbt:1","expected":false,"reviewed_version":"v1"},{"id":"gone","skip_reason":"not supported"}]
    ),
  )
  assert_eq(report.diagnostics.length(), 3)
  assert_eq(report.diagnostics[0].code, "local_mismatch")
  assert_eq(report.diagnostics[1].code, "review_version")
  assert_eq(report.diagnostics[2].code, "orphan_mapping")
}

///|
test "skipped metadata change invalidates reason even when behavior unchanged" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true,"disabled":true}]
    ),
    (
      #|[{"id":"a","input":1,"expected":true,"disabled":false}]
    ),
    mapping=(
      #|[{"id":"a","skip_reason":"upstream disabled","reviewed_version":"v2"}]
    ),
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.diagnostics[0].code, "skip_content_changed")
}

///|
test "skip formatting changes do not invalidate reason" {
  let report = run(
    (
      #|[{"id":"a","input":1,"expected":true}]
    ),
    (
      #|[{"expected":true,"input":1.0,"id":"a"}]
    ),
    mapping=(
      #|[{"id":"a","skip_reason":"unsupported","reviewed_version":"v2"}]
    ),
  )
  assert_eq(report.diagnostics.length(), 0)
}

///|
test "Markdown escapes untrusted names and markup" {
  let report = run(
    "[]",
    (
      #|[{"id":"<script>\n# fake | ` heading","input":"</code><img src=x>","expected":false}]
    ),
  )
  let markdown = report.to_markdown()
  assert_false(markdown.contains("<script>"))
  assert_false(markdown.contains("<img"))
  assert_true(markdown.contains("&#124;"))
  assert_true(markdown.contains("&lt;script&gt;"))
}

///|
test "invalid and misspelled config fields are rejected" {
  for
    extract in [
      "{\"cases\":\"/*\",\"expectd\":[\"/x\"]}", "{\"cases\":\"missing-slash\"}",
      "{\"cases\":\"/*\",\"id\":[]}", "{\"cases\":\"/*\",\"expected\":[]}", "{\"cases\":\"/~2\"}",
    ] {
    let config = "{\"name\":\"test\",\"old\":{\"file\":\"a\",\"version\":\"1\"},\"new\":{\"file\":\"b\",\"version\":\"2\"},\"extract\":" +
      extract +
      "}"
    try @moonportsync.parse_config(config) catch {
      _ => ()
    } noraise {
      _ => fail("expected configuration error")
    }
  }
}

///|
test "JSON pointer escaping and nested extraction preserve evidence paths" {
  let config =
    #|{"name":"pointers","old":{"file":"old","version":"1"},"new":{"file":"new","version":"2"},"extract":{"cases":"/a~1b/~0cases/*","id":["/a~1id"],"input":["/v~0"],"expected":["/"]}}
  let report = @moonportsync.compare_texts(
    (
      #|{"a/b":{"~cases":[{"a/id":"x","v~":1,"":true}]}}
    ),
    (
      #|{"a/b":{"~cases":[{"a/id":"x","v~":1,"":false}]}}
    ),
    "[]",
    config,
  )
  assert_eq(report.changes[0].new.unwrap().location, "new#/a~1b/~0cases/0")
}

///|
test "group context changes input even when child data stays the same" {
  let config =
    #|{"name":"groups","old":{"file":"old","version":"1"},"new":{"file":"new","version":"2"},"extract":{"groups":"/*","cases":"/tests/*","group_id":["/name"],"group_input":["/schema"],"id":["/id"],"input":["/data"],"expected":["/valid"]}}
  let report = @moonportsync.compare_texts(
    (
      #|[{"name":"g","schema":{"type":"string"},"tests":[{"id":"a","data":1,"valid":false}]}]
    ),
    (
      #|[{"name":"g","schema":{"type":"integer"},"tests":[{"id":"a","data":1,"valid":true}]}]
    ),
    "[]",
    config,
  )
  assert_eq(report.changes[0].kind, "input_and_expected_changed")
}

///|
test "selectors reject missing branches instead of reporting mass deletion" {
  try run("[]", "{}") catch {
    _ => ()
  } noraise {
    report => assert_eq(report.changes.length(), 0)
  }
  let report = run("[]", "null")
  assert_eq(report.diagnostics[0].code, "selector_missing")
  assert_true(report.needs_review())
}

///|
test "reordering cases produces stable sorted output" {
  let a = run(
    "[]",
    (
      #|[{"id":"longer","input":0,"expected":0},{"id":"a","input":0,"expected":0}]
    ),
  )
  assert_eq(a.changes[0].id, "[\"a\"]")
  assert_eq(a.changes[1].id, "[\"longer\"]")
}
