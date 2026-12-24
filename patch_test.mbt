///|
test "all subsets of disjoint changes replay and undo on reordered keyed rows" {
  let a : Json = [
    { "id": "a", "t": [0, 1, 2] },
    { "id": "b" },
    { "id": "c", "v": true },
    { "id": "d" },
  ]
  let b : Json = [
    { "id": "c", "v": "yes", "/": null },
    { "id": "a", "t": [9] },
    { "id": "e" },
  ]
  let count = @moonportsync.diff_data(a, b, key="/id").changes.length()
  assert_eq(count, 8)
  for mask in 0..<(1 << count) {
    let keep = [ for i in 0..<count if (mask & (1 << i)) != 0 => i ]
    let report = @moonportsync.diff_data(a, b, key="/id", keep~)
    let result = @moonportsync.apply_data_patch(a, Json::array(report.patch))
    assert_eq(
      @moonportsync.canonical_json(result.stringify()),
      @moonportsync.canonical_json(report.merged.stringify()),
    )
    let restored = @moonportsync.apply_data_patch(
      result,
      Json::array(report.undo),
    )
    assert_eq(
      @moonportsync.canonical_json(restored.stringify()),
      @moonportsync.canonical_json(a.stringify()),
    )
  }
}

///|
test "patch application preserves input and patch, exact tests, array insert and append" {
  let doc : Json = { "a/b": [1, 3] }
  let patch : Json = [
    { "op": "test", "path": "/a~1b/0", "value": 1.0 },
    { "op": "add", "path": "/a~1b/1", "value": 2 },
    { "op": "add", "path": "/a~1b/-", "value": { "x": true } },
    { "op": "replace", "path": "/a~1b/3/x", "value": false },
  ]
  let original = patch.stringify()
  json_inspect(@moonportsync.apply_data_patch(doc, patch), content={
    "a/b": [1, 2, 3, { "x": false }],
  })
  assert_eq(patch.stringify(), original)
  json_inspect(doc, content={ "a/b": [1, 3] })
  json_inspect(
    @moonportsync.apply_data_patch(doc, [
      { "op": "replace", "path": "", "value": null },
    ]),
    content=null,
  )
}

///|
test "invalid patch fails without mutating its baseline" {
  let doc : Json = { "a": [1] }
  let bad : Array[Json] = [
    { "op": "add", "path": "/a/02", "value": 0 },
    { "op": "replace", "path": "/a/-", "value": 2 },
    { "op": "replace", "path": "/missing", "value": 1 },
    { "op": "test", "path": "/a/0", "value": 0 },
    { "op": "remove", "path": "/a/2" },
    { "op": "remove", "path": "" },
    { "op": "copy", "path": "/x", "from": "/a" },
    { "op": "add", "path": "/a/1" },
    { "op": "remove", "path": "/~2" },
    { "op": "remove", "path": "/a/0/x" },
    { "op": "remove", "path": "/gone/x" },
  ]
  for step in bad {
    try
      @moonportsync.apply_data_patch(doc, [
        { "op": "add", "path": "/x", "value": true },
        step,
      ])
    catch {
      e => assert_true(e.to_string().contains("第 2 步"))
    } noraise {
      _ => fail("accepted bad patch")
    }
    json_inspect(doc, content={ "a": [1] })
  }
}
