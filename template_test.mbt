///|
test "local template is pending even when input and expectation are prefilled" {
  let config =
    #|{"name":"template","old":{"file":"old.json","version":"v1"},"new":{"file":"new.json","version":"v2"},"extract":{"cases":"/*"}}
  let text = "[{\"id\":\"a\",\"input\":1,\"expected\":null}]"
  let template = @moonportsync.local_template([{ name: "", text, }], config)
  let report = @moonportsync.compare_texts("[]", text, template, config)
  assert_eq(report.changes[0].local_status, "pending")
  assert_true(report.needs_review())
  assert_true(template.contains("\"expected\": null"))
  assert_false(template.contains("reviewed_version"))
  try
    @moonportsync.local_template(
      [{ name: "", text: "[{\"input\":1}]", }],
      config,
    )
  catch {
    _ => ()
  } noraise {
    _ => fail("incomplete templates must not silently omit records")
  }
}
