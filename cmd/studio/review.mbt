///|
fn record_id(value : Json) -> String raise {
  let id = match value {
    { "id": String(s), .. } => Json::array([Json::string(s)])
    { "id": Array(parts), .. } => Json::array(parts)
    _ => raise @sync.Invalid("本地清单中存在无效 ID")
  }
  @sync.canonical_json(id.stringify())
}

///|
/// Only explicit maintenance decisions become evidence. The existing
/// comparison validates every record before and after replacing one item.
fn review(q : Request, report : @sync.Report) -> Json raise {
  guard q.id is Some(display_id) &&
    q.status is Some(status) &&
    @sync.read_data(q.mapping, "json") is Array(records) else {
    raise @sync.Invalid("缺少复核信息")
  }
  let id = @sync.canonical_json(display_id)
  let detail = q.detail.unwrap_or("").trim().to_owned()
  for change in report.changes {
    if change.id != id || change.local_status == "mapping_ambiguous" {
      continue
    }
    let fields : Map[String, Json] = {
      "id": @sync.readable_id(id),
      "status": Json::string(status),
      "reviewed_version": Json::string(report.new.version),
    }
    match (change.new, status) {
      (None, "removed") => ()
      (Some(c), "ported" | "skipped") => {
        if detail == "" {
          raise @sync.Invalid("请填写测试位置或跳过原因")
        }
        fields["input"] = c.input
        fields["expected"] = c.expected
        if status == "ported" {
          fields["location"] = Json::string(detail)
        } else {
          fields["skip_reason"] = Json::string(detail)
          fields["content"] = c.content
        }
      }
      _ => raise @sync.Invalid("该用例不支持此复核状态")
    }
    let updated : Array[Json] = []
    for record in records {
      if record_id(record) != id {
        updated.push(record)
      }
    }
    updated.push(Json::object(fields))
    let text = Json::array(updated).stringify(indent=2) + "\n"
    ignore(@sync.compare_texts(q.left, q.right, text, q.config))
    return Json::string(text)
  }
  raise @sync.Invalid("请先消除重复映射，或刷新比较结果")
}

///|
fn compare_tests(q : Request) -> Json raise {
  if q.action == "template" {
    return Json::string(
      @sync.local_template([{ name: "", text: q.right, }], q.config),
    )
  }
  let r = @sync.compare_texts(q.left, q.right, q.mapping, q.config)
  match q.action {
    "review" => return review(q, r)
    "json" => return Json::string(r.to_json_string())
    "markdown" => return Json::string(r.to_markdown())
    _ => ()
  }
  let rows : Array[Json] = []
  let changes = r.changes.copy()
  changes.append(r.candidates)
  for c in changes {
    let fields : Map[String, Json] = {
      "kind": Json::string(c.kind),
      "path": Json::string(@sync.readable_id(c.id).stringify()),
      "status": Json::string(c.local_status),
      "risk": Json::boolean(
        [
          "stale_expectation", "skip_invalidated", "pairing_uncertain", "mapping_ambiguous",
        ].contains(c.local_status),
      ),
    }
    if c.mapping is Some(m) {
      fields["location"] = Json::string(m.location.unwrap_or(""))
      fields["reason"] = Json::string(m.skip_reason.unwrap_or(""))
      if m.expected is Some(v) {
        fields["localExpected"] = Json::string(v.stringify())
      }
    }
    for (name, side) in [("before", c.old), ("after", c.new)] {
      if side is Some(item) {
        let view = Json::object({
          "input": item.input,
          "expected": item.expected,
        })
        fields[name] = Json::string(view.stringify(indent=2))
        fields[name + "Location"] = Json::string(item.location)
      }
    }
    rows.push(Json::object(fields))
  }
  for d in r.diagnostics {
    rows.push(
      Json::object({
        "kind": "diagnostic",
        "path": Json::string(d.code),
        "message": Json::string(d.message),
        "locations": @json.to_json(d.locations),
        "risk": true,
      }),
    )
  }
  Json::object({
    "rows": Json::array(rows),
    "version": Json::string(r.new.version),
    "unchanged": @json.to_json(r.unchanged),
    "needsReview": Json::boolean(r.needs_review()),
  })
}
