///|
test "pending evidence never clears review but complete ported evidence does" {
  let old = "[{\"id\":\"a\",\"input\":1,\"expected\":true}]"
  let new = "[{\"id\":\"a\",\"input\":2,\"expected\":false}]"
  for
    (mapping, status, review) in [
      (
        "[{\"id\":\"a\",\"status\":\"pending\",\"input\":2,\"expected\":false,\"reviewed_version\":\"v2\"}]",
        "pending", true,
      ),
      (
        "[{\"id\":\"a\",\"status\":\"ported\",\"location\":\"a.mbt:1\",\"input\":2,\"expected\":false,\"reviewed_version\":\"v1\"}]",
        "version_unreviewed", true,
      ),
      (
        "[{\"id\":\"a\",\"status\":\"ported\",\"location\":\"a.mbt:1\",\"input\":1,\"expected\":false,\"reviewed_version\":\"v2\"}]",
        "input_unreviewed", true,
      ),
      (
        "[{\"id\":\"a\",\"status\":\"ported\",\"location\":\"a.mbt:1\",\"input\":2,\"expected\":false,\"reviewed_version\":\"v2\"}]",
        "ported_confirmed", false,
      ),
    ] {
    let report = run(old, new, mapping~)
    assert_eq(report.changes.length(), 1)
    assert_eq(report.changes[0].local_status, status)
    assert_eq(report.needs_review(), review)
  }
}

///|
test "skip confirmation includes metadata and never claims ported" {
  let old = "[{\"id\":\"a\",\"input\":1,\"expected\":true,\"disabled\":true}]"
  let new = "[{\"id\":\"a\",\"input\":1,\"expected\":true,\"disabled\":false}]"
  let stale = run(
    old,
    new,
    mapping=(
      #|[{"id":"a","status":"skipped","skip_reason":"unsupported","reviewed_version":"v2","input":1,"expected":true,"content":{"id":"a","input":1,"expected":true,"disabled":true}}]
    ),
  )
  assert_true(stale.needs_review())
  assert_true(stale.diagnostics.any(d => d.code == "skip_content_changed"))
  let fresh = run(
    old,
    new,
    mapping=(
      #|[{"id":"a","status":"skipped","skip_reason":"still unsupported","reviewed_version":"v2","input":1,"expected":true,"content":{"id":"a","input":1,"expected":true,"disabled":false}}]
    ),
  )
  assert_false(fresh.needs_review())
}

///|
test "explicit removal confirmation closes review without removing evidence" {
  let report = run(
    "[{\"id\":\"a\",\"input\":1,\"expected\":true}]",
    "[]",
    mapping=(
      #|[{"id":"a","status":"removed","reviewed_version":"v2"}]
    ),
  )
  assert_eq(report.changes[0].local_status, "removal_confirmed")
  assert_false(report.needs_review())
}

///|
test "object group keys and tuples retain exact typed identities across files" {
  let config =
    #|{"name":"keys","old":{"file":"old","version":"v1"},"new":{"file":"new","version":"v2"},"extract":{"groups":"/*","cases":"/testcases/*","group_id":["$file","$key"],"id":["/0"],"group_input":["/variables"],"input":["/0"],"expected":["/1"]}}
  let old = "{\"level/~1\":{\"variables\":{\"x\":1},\"testcases\":[[\"{x}\",\"1\"]]}}"
  let new = "{\"level/~1\":{\"variables\":{\"x\":1},\"testcases\":[[\"{x}\",\"2\"]]}}"
  let report = @moonportsync.compare_files(
    [{ name: "a.json", text: old, }, { name: "b.json", text: old, }],
    [{ name: "b.json", text: old, }, { name: "a.json", text: new, }],
    "[]",
    config,
  )
  assert_eq(report.changes.length(), 1)
  assert_eq(report.unchanged, 1)
  assert_eq(report.changes[0].id, "[\"a.json\",\"level/~1\",\"{x}\"]")
  assert_eq(
    report.changes[0].new.unwrap().location,
    "new/a.json#/level~1~01/testcases/0",
  )
  assert_eq(report.diagnostics.length(), 0)
}

///|
test "branch failure preserves healthy siblings and uncertain removal evidence" {
  let config =
    #|{"name":"branches","old":{"file":"old","version":"v1"},"new":{"file":"new","version":"v2"},"extract":{"groups":"/*","cases":"/tests/*"}}
  let report = @moonportsync.compare_texts(
    "[{\"tests\":[{\"id\":\"a\",\"input\":1,\"expected\":1}]},{\"tests\":[{\"id\":\"b\",\"input\":1,\"expected\":1}]}]",
    "[{}, {\"tests\":[{\"id\":\"b\",\"input\":1,\"expected\":2}]}]", "[]", config,
  )
  assert_eq(report.changes.length(), 1)
  assert_eq(report.changes[0].id, "[\"b\"]")
  assert_eq(report.candidates.length(), 1)
  assert_eq(report.candidates[0].kind, "candidate_removed")
  assert_true(report.diagnostics.any(d => d.code == "selector_missing"))
  assert_true(report.to_markdown().contains("candidate_removed"))
}

///|
test "incomplete extraction keeps all candidate additions visible" {
  let report = run(
    "[{\"input\":1,\"expected\":1}]", "[{\"id\":\"a\",\"input\":1,\"expected\":1},{\"id\":\"b\",\"input\":2,\"expected\":2}]",
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.candidates.length(), 2)
  assert_eq(report.diagnostics.length(), 1)
  assert_true(report.needs_review())
}

///|
test "field summaries point to exact nested input and expectation changes" {
  let report = run(
    "[{\"id\":\"a\",\"input\":{\"x\":1},\"expected\":{\"a/b\":true}}]", "[{\"id\":\"a\",\"input\":{\"x\":2},\"expected\":{\"a/b\":false}}]",
  )
  assert_true(report.to_markdown().contains("/input/x"))
  assert_true(report.to_markdown().contains("/expected/a~1b"))
}

///|
test "canonical numeric output is valid JSON and can be normalized again" {
  for number in ["2", "9007199254740993", "1e400", "1e-400"] {
    let key = @moonportsync.canonical_json(number)
    assert_eq(@moonportsync.canonical_json(key), key)
  }
}

///|
test "object key survives an empty case selector and is distinct from group key" {
  let config =
    #|{"name":"keys","old":{"file":"old","version":"v1"},"new":{"file":"new","version":"v2"},"extract":{"groups":"/*","cases":"","id":["$key"],"input":["$group_key"],"expected":[""]}}
  let report = @moonportsync.compare_texts(
    "{\"a/b\":1}", "{\"a/b\":2}", "[]", config,
  )
  assert_eq(report.changes[0].id, "[\"a/b\"]")
  assert_eq(report.changes[0].kind, "expected_changed")
}

///|
test "duplicate identity across files never pairs with a winner" {
  let config =
    #|{"name":"duplicates","old":{"file":"old","version":"v1"},"new":{"file":"new","version":"v2"},"extract":{"cases":"/*"}}
  let text = "[{\"id\":\"a\",\"input\":1,\"expected\":true}]"
  let report = @moonportsync.compare_files(
    [{ name: "a.json", text, }, { name: "b.json", text, }],
    [{ name: "a.json", text, }],
    "[]",
    config,
  )
  assert_eq(report.changes.length(), 0)
  assert_eq(report.diagnostics[0].code, "duplicate_id")
  assert_eq(report.diagnostics[0].locations.length(), 2)
}

///|
test "invalid explicit statuses cannot certify a record" {
  for
    mapping in [
      "[{\"id\":\"a\",\"status\":\"done\",\"location\":\"a.mbt\"}]", "[{\"id\":\"a\",\"status\":\"ported\",\"skip_reason\":\"unsupported\"}]",
      "[{\"id\":\"a\",\"status\":\"skipped\",\"location\":\"a.mbt\"}]", "[{\"id\":\"a\",\"status\":\"ported\"}]",
    ] {
    try run("[]", "[]", mapping~) catch {
      _ => ()
    } noraise {
      _ => fail("invalid local evidence accepted")
    }
  }
}

///|
test "unchanged pending and stale input records remain actionable" {
  let text = "[{\"id\":\"a\",\"input\":2,\"expected\":true}]"
  for
    mapping in [
      "[{\"id\":\"a\",\"status\":\"pending\",\"reviewed_version\":\"v2\",\"input\":2,\"expected\":true}]",
      "[{\"id\":\"a\",\"status\":\"ported\",\"location\":\"a.mbt\",\"reviewed_version\":\"v2\",\"input\":1,\"expected\":true}]",
    ] {
    let report = run(text, text, mapping~)
    assert_true(report.needs_review())
    assert_eq(report.diagnostics[0].code, "local_unconfirmed")
  }
}

///|
test "long report values retain escaped full evidence in expandable details" {
  let value = "x".repeat(300) + "</pre><script>alert(1)</script>"
  let new = "[{\"id\":\"a\",\"input\":1,\"expected\":\"" + value + "\"}]"
  let report = run("[{\"id\":\"a\",\"input\":1,\"expected\":true}]", new)
  let md = report.to_markdown()
  assert_true(md.contains("<details>"))
  assert_true(md.contains("&lt;script&gt;"))
  assert_false(md.contains("<script>"))
  assert_true(report.to_json_string().contains(value))
}

///|
test "cell truncation respects unicode scalar boundaries around surrogate pairs" {
  // 238 x chars + leading quote = 239 code units; 𝄞 spans units 239..240.
  let value = "x".repeat(238) + "𝄞tail"
  let new = "[{\"id\":\"a\",\"input\":1,\"expected\":\"" + value + "\"}]"
  let report = run("[{\"id\":\"a\",\"input\":1,\"expected\":true}]", new)
  let md = report.to_markdown()
  let expected_prefix = "\"" + "x".repeat(238) + "𝄞…"
  assert_true(md.contains("<code>" + expected_prefix + "</code>"))
  assert_true(md.contains("<details>"))
  // The two JSON quotes plus 238 musical symbols fit exactly in the preview.
  let exact = "𝄞".repeat(238)
  let fits = run(
    "[]",
    "[{\"id\":\"a\",\"input\":1,\"expected\":\"" + exact + "\"}]",
  )
  let full = fits.to_markdown()
  assert_true(full.contains("<code>\"" + exact + "\"</code>"))
  assert_false(full.contains("<details>"))
}
