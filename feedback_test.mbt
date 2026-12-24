///|
test "paired rows preserve CSV column order, signed decimals and appended columns" {
  let old = @moonportsync.read_data(
    "商品,sku,库存,单价,仓库\n键盘,a,-5,-12.5,杭州\n鼠标,b,8,-0.25,上海",
    "csv",
  )
  let new = @moonportsync.read_data(
    "sku,库存,商品,仓库,单价,备注,分类\nb,8,鼠标,上海,-0.25,a,2\na,-6,键盘,杭州,-12.5,b,1",
    "csv",
  )
  let r = @moonportsync.diff_data(old, new, key="/sku")
  let out = r.render("csv")
  assert_true(
    out.has_prefix(
      "\u{FEFF}\"sku\",\"商品\",\"库存\",\"单价\",\"仓库\",\"备注\",\"分类\"\r\n",
    ),
  )
  let reimported = @moonportsync.read_data(out, "csv")
  assert_true(
    @moonportsync.diff_data(r.merged, reimported, key="/sku").changes.is_empty(),
  )
  let unchanged = @moonportsync.diff_data(old, old)
  assert_true(
    unchanged
    .render("csv")
    .has_prefix("\u{FEFF}\"商品\",\"sku\",\"库存\",\"单价\",\"仓库\""),
  )
}

///|
test "decimal exception excludes formula-like text, whitespace and operators" {
  let items : Json = [
    { "v": "-5" },
    { "v": "-0.50" },
    { "v": "-12+5" },
    { "v": "-SUM(A1)" },
    { "v": " -12" },
    { "v": "-1.5e2" },
    { "v": "-1.2.3" },
    { "v": "-" },
    { "v": "=1+2" },
    { "v": "+1+1" },
    { "v": "\t-5" },
    { "v": "@x" },
  ]
  let out = @moonportsync.diff_data([], items).render("csv")
  json_inspect(@moonportsync.read_data(out, "csv"), content=[
    { "v": "-5" },
    { "v": "-0.50" },
    { "v": "'-12+5" },
    { "v": "'-SUM(A1)" },
    { "v": "' -12" },
    { "v": "'-1.5e2" },
    { "v": "'-1.2.3" },
    { "v": "'-" },
    { "v": "'=1+2" },
    { "v": "'+1+1" },
    { "v": "'\t-5" },
    { "v": "'@x" },
  ])
}

///|
test "tabular errors consistently identify header or one-based nonblank data record" {
  for
    (text, prefix) in [
      ("id,\"bad\"x\n1,2", "表头"),
      ("i\"d,a", "表头"),
      ("\"id", "表头"),
      ("id,n\n1,\"bad\"x", "第 1 条记录"),
      ("id,n\n1", "第 1 条记录"),
      ("id,n\n1,\"a\r\nb\"\r\n\r\n2,\"bad", "第 2 条记录"),
      ("id,n\n1,x\n2,y,z", "第 2 条记录"),
    ] {
    try @moonportsync.read_data(text, "csv") catch {
      e => assert_true(e.to_string().has_prefix(prefix))
    } noraise {
      _ => fail("expected malformed table")
    }
  }
}

///|
test "malformed patch reports step, object shape, missing op and pointer errors in Chinese" {
  let cases : Array[(Json, String)] = [
    (123, "补丁步骤必须是对象"),
    ({}, "缺少非空字符串 op"),
    ({ "op": "", "path": "" }, "缺少非空字符串 op"),
    ({ "op": "remove", "path": "a" }, "路径必须以 / 开头"),
    ({ "op": "remove", "path": "/~9" }, "路径转义无效"),
  ]
  for (step, detail) in cases {
    try @moonportsync.apply_data_patch({}, [step]) catch {
      e => assert_true(e.to_string().contains("第 1 步 · " + detail))
    } noraise {
      _ => fail("accepted malformed step")
    }
  }
}

///|
test "readable IDs in local templates preserve exact identity across equivalent numeric spellings" {
  let config =
    #|{"name":"numbers","old":{"file":"old.json","version":"a"},"new":{"file":"new.json","version":"b"},"extract":{"cases":"/*","id":["/id","/part"]}}
  let text =
    #|[{"id":100,"part":{"big":9007199254740993,"small":[0.005,-12.50],"huge":1e500},"input":1,"expected":true}]
  let mapping = @moonportsync.local_template([{ name: "", text, }], config)
  let compact = @moonportsync.read_data(mapping, "json").stringify()
  assert_true(
    compact.contains(
      "\"id\":[100,{\"big\":9007199254740993,\"huge\":1e500,\"small\":[0.005,-12.5]}]",
    ),
  )
  let report = @moonportsync.compare_texts("[]", text, mapping, config)
  assert_eq(report.changes[0].local_status, "pending")
  assert_true(report.diagnostics.is_empty())
}
