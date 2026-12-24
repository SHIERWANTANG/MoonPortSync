///|
fn sample_request(left : String, right : String, action : String) -> String {
  Json::object({
    "action": Json::string(action),
    "mode": "table",
    "left": Json::string(left),
    "right": Json::string(right),
    "lf": "json",
    "rf": "csv",
    "key": "/id",
    "ignore": [],
    "keep": [],
    "config": "",
    "mapping": "[]",
  }).stringify()
}

///|
test "column suggestions isolate sides, actual comparison remains strict" {
  json_inspect(handle(sample_request("[{", "id,quantity\n1,8", "columns")), content=[
    "id", "quantity",
  ])
  json_inspect(handle(sample_request("[{\"ok\":1}]", "x,x\n1,1", "columns")), content=[
    "ok",
  ])
  json_inspect(handle(sample_request("[{", "x,x\n1,1", "columns")), content=[])
  assert_true(
    @json.parse(ask(sample_request("[{", "id,quantity\n1,8", "compare")))
    is { "error": String(_), .. },
  )
}

///|
test "worker output cache follows choices and cannot return a stale project" {
  let a = "[{\"id\":\"1\",\"qty\":\"5\"}]"
  let b = "id,qty\n1,6"
  let apply = "{\"render\":\"patch\",\"keep\":[]}"
  let retain = "{\"render\":\"patch\",\"keep\":[0]}"
  ignore(handle(sample_request(a, b, "compare")))
  let initial = handle(apply)
  assert_true(initial is String(s) && s.contains("/0/qty"))
  json_inspect(handle(retain), content="[]\n")
  ignore(handle(sample_request("bad", "id,x\n1,1", "columns")))
  assert_true(handle(apply) == initial)
  ignore(handle(sample_request(a, "id,qty\n1,5", "compare")))
  json_inspect(handle(apply), content="[]\n")
  ignore(ask(sample_request("bad", b, "compare")))
  assert_true(@json.parse(ask(apply)) is { "error": String(_), .. })
}
