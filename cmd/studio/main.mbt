///|
/// Only the small request envelope goes through the browser JSON codec.
/// User values stay as strings across the FFI, even for previews.
#derive(FromJson)
priv struct Request {
  mode : String
  action : String
  left : String
  right : String
  lf : String
  rf : String
  key : String
  ignore : Array[String]
  keep : Array[Int32]
  config : String
  mapping : String
  id : String?
  status : String?
  detail : String?
}

///|
fn data(text : String, format : String, side : String) -> Json raise {
  @sync.read_data(text, format) catch {
    e => {
      let hint = match format {
        "json" => "请检查 JSON 的引号、逗号、括号和重复键。"
        "jsonl" => "请确认每行都是一条完整的 JSON。"
        _ => ""
      }
      raise @sync.Invalid(side + " · " + hint + e.to_string())
    }
  }
}

///|
priv struct Comparison {
  old : Json
  new : Json
  key : String
  ignore : Array[String]
  mut keep : Array[Int32]
  mut report : @sync.DataReport
}

///|
/// Exactly one comparison lives in a worker. Preview and export can reuse
/// its parsed documents, including when the merge selection has changed.
let recent : Ref[Comparison?] = Ref(None)

///|
fn render_recent(format : String, keep : Array[Int32]) -> Json raise {
  guard recent.val is Some(c) else {
    raise @sync.Invalid("请重新载入比较数据")
  }
  if c.keep != keep {
    c.report = @sync.diff_data(c.old, c.new, key=c.key, ignore=c.ignore, keep~)
    c.keep = keep
  }
  Json::string(c.report.render(format))
}

///|
fn compare_data(q : Request) -> Json raise {
  let old = data(q.left, q.lf, "旧版")
  let new = data(q.right, q.rf, "新版")
  let report = @sync.diff_data(
    old,
    new,
    key=q.key,
    ignore=q.ignore,
    keep=q.keep,
  )
  recent.val = Some({
    old,
    new,
    key: q.key,
    ignore: q.ignore,
    keep: q.keep,
    report,
  })
  if q.action != "compare" {
    return Json::string(report.render(q.action))
  }
  let rows : Array[Json] = []
  for c in report.changes {
    let fields : Map[String, Json] = {
      "kind": Json::string(c.kind),
      "path": Json::string(c.path),
      "risk": Json::boolean(c.risk),
      "ignored": Json::boolean(c.ignored),
      "oldPath": Json::string(c.old_path),
      "newPath": Json::string(c.new_path),
    }
    if c.row is Some(row) {
      fields["row"] = Json::string(row)
    }
    if c.before is Some(v) {
      fields["before"] = Json::string(v.stringify())
    }
    if c.after is Some(v) {
      fields["after"] = Json::string(v.stringify())
    }
    rows.push(Json::object(fields))
  }
  Json::object({
    "rows": Json::array(rows),
    "left": Json::string(old.stringify(indent=2)),
    "right": Json::string(new.stringify(indent=2)),
  })
}

///|
fn handle(request : String) -> Json raise {
  let envelope = @json.parse(request)
  if envelope is { "render": String(format), "keep": keep, .. } {
    return render_recent(format, @json.from_json(keep))
  }
  let q : Request = @json.from_json(envelope)
  if q.action == "compare" {
    recent.val = None
  }
  if q.action == "apply" {
    let output = @sync.apply_data_patch(
      data(q.left, "json", "原始数据"),
      data(q.right, "json", "补丁"),
    )
    return Json::string(output.stringify(indent=2) + "\n")
  }
  if q.action == "pretty" {
    return Json::string(data(q.left, "json", "JSON").stringify(indent=2))
  }
  if q.action == "columns" {
    let columns : Array[String] = []
    for (text, format) in [(q.left, q.lf), (q.right, q.rf)] {
      if text.trim().is_empty() {
        continue
      }
      // An incomplete edit on one side must not hide the other side's keys.
      // Full comparisons still reject either malformed input.
      let input = @sync.read_data(text, format) catch { _ => continue }
      if input is Array([Object(first), ..]) {
        for k, _ in first {
          if !columns.contains(k) && columns.length() < 128 {
            columns.push(k)
          }
        }
      }
    }
    return @json.to_json(columns)
  }
  if q.mode == "test" {
    return compare_tests(q)
  }
  compare_data(q)
}

///|
fn ask(request : String) -> String {
  try handle(request) catch {
    err => Json::object({ "error": Json::string(err.to_string()) }).stringify()
  } noraise {
    response => Json::object({ "value": response }).stringify()
  }
}

///|
extern "js" fn install(ask : (String) -> String) -> Unit =
  #| ask => { self.onmessage = event => self.postMessage(ask(event.data)); }

///|
fn main {
  install(ask)
}
