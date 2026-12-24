///|
test "CSV preserves quotes, empty cells, embedded delimiters and line breaks" {
  json_inspect(
    @moonportsync.read_data(
      "\u{FEFF}id,note,end\r\n001,\"a,\"\"b\"\"\r\nc\",\r\n002,,值", "csv",
    ),
    content=[
      { "id": "001", "note": "a,\"b\"\r\nc", "end": "" },
      { "id": "002", "note": "", "end": "值" },
    ],
  )
  json_inspect(@moonportsync.read_data("key\tvalue\r\nα\t\"😀\"\n", "tsv"), content=[
    { "key": "α", "value": "😀" },
  ])
  json_inspect(
    @moonportsync.read_data("\n{\"id\":1}\r\n  \n{\"id\":2}", "ndjson"),
    content=[{ "id": 1 }, { "id": 2 }],
  )
}

///|
test "refuse ambiguous tabular inputs and duplicate keys" {
  for
    (text, format) in [
      ("id,id\na,b", "csv"),
      ("id,\na,b", "csv"),
      ("id\nx,y", "csv"),
      ("id,name\nbad", "csv"),
      ("id\n\"bad", "csv"),
      ("id\n\"a\"b", "csv"),
      ("id\na\"b", "csv"),
      ("{\n}\n", "jsonl"),
      ("{\"id\":1,\"id\":2}", "json"),
      ("abc", "xml"),
    ] {
    try @moonportsync.read_data(text, format) catch {
      _ => ()
    } noraise {
      _ => fail("accepted " + text)
    }
  }
}

///|
test "compare exact numbers, missing values, null, bool, escaped paths and wildcards" {
  let a = @moonportsync.read_data(
    (
      #|{"tags":[{"t":1,"v":null}],"id":9007199254740993,"n":1.0,"a/b~z":true}
    ),
    "json",
  )
  let b = @moonportsync.read_data(
    (
      #|{"tags":[{"t":2}],"id":9007199254740992,"n":1e0,"a/b~z":false}
    ),
    "json",
  )
  let r = @moonportsync.diff_data(a, b, ignore=["/tags/*/t"])
  assert_eq(r.changes.length(), 4)
  assert_eq(r.changes[0].kind, "modified")
  assert_eq(r.changes[0].path, "/a~1b~0z")
  assert_true(r.changes[2].ignored)
  assert_true(r.changes[3].risk)
  assert_eq(r.changes[3].before, Some(Json::null()))
  assert_true(r.render("undo").contains("9007199254740993"))
  assert_true(r.render("merged").contains("9007199254740992"))
  json_inspect(r.patch, content=[
    { "op": "replace", "path": "/a~1b~0z", "value": false },
    { "op": "replace", "path": "/id", "value": 9007199254740992 },
    { "op": "remove", "path": "/tags/0/v" },
  ])
}

///|
test "root replacement and undo distinguish absent from null" {
  let r = @moonportsync.diff_data(Json::null(), true)
  assert_true(r.changes[0].risk)
  assert_eq(r.changes[0].kind, "type")
  json_inspect(r.patch, content=[{ "op": "replace", "path": "", "value": true }])
  json_inspect(r.undo, content=[{ "op": "replace", "path": "", "value": null }])
}

///|
test "key alignment, descending deletes, edits before removals, append and reverse" {
  let a : Json = [{ "id": 1 }, { "id": 2 }, { "id": 3 }, { "id": 4, "x": 1 }]
  let b : Json = [{ "id": 4, "x": 2 }, { "id": 2 }, { "id": 5 }]
  let r = @moonportsync.diff_data(a, b, key="/id")
  json_inspect(r.merged, content=[{ "id": 2 }, { "id": 4, "x": 2 }, { "id": 5 }])
  json_inspect(r.patch, content=[
    { "op": "replace", "path": "/3/x", "value": 2 },
    { "op": "remove", "path": "/2" },
    { "op": "remove", "path": "/0" },
    { "op": "add", "path": "/2", "value": { "id": 5 } },
  ])
  json_inspect(r.undo, content=[
    { "op": "remove", "path": "/2" },
    { "op": "add", "path": "/0", "value": { "id": 1 } },
    { "op": "add", "path": "/2", "value": { "id": 3 } },
    { "op": "replace", "path": "/3/x", "value": 1 },
  ])
  let partial = @moonportsync.diff_data(a, b, key="/id", keep=[1])
  json_inspect(partial.merged, content=[
    { "id": 2 },
    { "id": 3 },
    { "id": 4, "x": 2 },
    { "id": 5 },
  ])
  assert_eq(partial.changes[0].new_path, "/0/x")
  assert_eq(partial.changes[3].old_path, "/3")
}

///|
test "partial array merges retain stable order, append without gaps" {
  let r = @moonportsync.diff_data(
    { "a": [0, 1, 2, 3], "b": [] },
    { "a": [0], "b": [4, 5, 6] },
    keep=[1, 3, 5],
  )
  json_inspect(r.merged, content={ "a": [0, 2], "b": [5] })
  json_inspect(r.patch, content=[
    { "op": "remove", "path": "/a/3" },
    { "op": "remove", "path": "/a/1" },
    { "op": "add", "path": "/b/0", "value": 5 },
  ])
  json_inspect(r.undo, content=[
    { "op": "remove", "path": "/b/0" },
    { "op": "add", "path": "/a/1", "value": 1 },
    { "op": "add", "path": "/a/3", "value": 3 },
  ])
}

///|
test "validate numeric and string keys and rules" {
  let r = @moonportsync.diff_data(
    [{ "id": "1" }, { "id": 1 }],
    [{ "id": 1.0 }, { "id": "1" }],
    key="/id",
  )
  assert_true(r.changes.is_empty())
  let invalid : Array[Json] = [
    [{ "id": 1 }, { "id": 1.0 }],
    [{ "id": null }],
    [{ "id": "" }],
    [{}],
    [{ "id": [] }],
    {},
  ]
  for a in invalid {
    try @moonportsync.diff_data(a, [], key="/id") catch {
      _ => ()
    } noraise {
      _ => fail("accepted bad key")
    }
  }
  for rule in ["", "bad", "/~3"] {
    try @moonportsync.diff_data([], [], ignore=[rule]) catch {
      _ => ()
    } noraise {
      _ => fail("accepted bad rule")
    }
  }
  try @moonportsync.diff_data([], [], keep=[0]) catch {
    _ => ()
  } noraise {
    _ => fail("accepted stale selection")
  }
}

///|
test "report hides unrelated data, marks ignored changes and escapes Markdown" {
  let r = @moonportsync.diff_data(
    { "secret": "private", "<|>": 0 },
    { "secret": "private", "<|>": 1 },
    ignore=["/<|>"],
  )
  assert_false(r.render("json").contains("private"))
  assert_true(r.render("markdown").contains("&lt;&#124;&gt;"))
  assert_true(r.render("json").contains("\"ignored\": true"))
  assert_true(r.patch.is_empty())
}

///|
test "CSV output quotes data, distinguishes decimals and guards spreadsheet text" {
  let items : Json = [
    { "id": "001", "v": "=1+1", "text": "甲,\n\"乙\"" },
    { "id": "002", "v": -2, "text": "  @SUM(A1)" },
  ]
  let r = @moonportsync.diff_data([], items, key="/id")
  let out = r.render("csv")
  assert_true(out.has_prefix("\u{FEFF}\"id\","))
  json_inspect(@moonportsync.read_data(out, "csv"), content=[
    { "id": "001", "v": "'=1+1", "text": "甲,\n\"乙\"" },
    { "id": "002", "v": "-2", "text": "'  @SUM(A1)" },
  ])
  let bad : Array[Json] = [[], {}, [{ "x": {} }], [{ "x": [] }]]
  for source in bad {
    let rep = @moonportsync.diff_data([], source)
    try rep.render("csv") catch {
      _ => ()
    } noraise {
      _ => fail("ambiguous CSV")
    }
  }
}
