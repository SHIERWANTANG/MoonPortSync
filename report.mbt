///|
fn html(s : String) -> String {
  s
  .replace_all(old="&", new="&amp;")
  .replace_all(old="<", new="&lt;")
  .replace_all(old=">", new="&gt;")
  .replace_all(old="|", new="&#124;")
  .replace_all(old="\r", new="&#13;")
  .replace_all(old="\n", new="&#10;")
  .replace_all(old="`", new="&#96;")
}

///|
fn code(s : String) -> String {
  "<code>" + html(s) + "</code>"
}

///|
/// Return the escaped preview and whether it omits part of the value.
fn cell(value : Json?) -> (String, Bool) {
  guard value is Some(v) else { return ("—", false) }
  let text = v.stringify()
  let limit = 240
  if text.length() > limit &&
    text.offset_of_nth_char(limit) is Some(end) &&
    end < text.length() {
    (code(text[:end].to_owned() + "…"), true)
  } else {
    (code(text), false)
  }
}

///|
fn status_text(status : String) -> String {
  match status {
    "pending" => "已登记待移植；完成测试后再确认"
    "input_unreviewed" =>
      "输入证据缺失或不一致；核对实际测试输入"
    "ported_confirmed" =>
      "维护者已确认新版本输入与预期；保留变化记录"
    "skip_confirmed" =>
      "维护者已重新确认跳过理由及完整用例内容"
    "removal_confirmed" => "维护者已确认上游删除及本地处理"
    "removal_unreviewed" => "删除状态与当前上游或版本不符"
    "pairing_uncertain" =>
      "提取不完整；这是候选新增/删除，先解决缺失 ID 或选择器诊断"
    "stale_expectation" =>
      "本地记录仍为不同预期；修改并运行本地测试"
    "skip_invalidated" =>
      "已跳过用例发生变化；重新核对跳过理由"
    "expectation_unknown" =>
      "上游内容改变，待核对本地测试（未记录本地预期）"
    "version_unreviewed" =>
      "预期记录一致；仍需核对输入并确认新版本"
    "record_matches" =>
      "记录与新版本预期一致；仍需运行实际本地测试"
    "removed_mapping" => "上游用例已删除；核对本地映射的去留"
    "mapping_ambiguous" => "本地映射重复；先消除歧义"
    _ => "没有本地映射；补充测试或记录明确的跳过理由"
  }
}

///|
fn risk(change : Change) -> Int32 {
  if resolved(change.local_status) {
    return 4
  }
  if change.local_status == "skip_invalidated" ||
    change.local_status == "stale_expectation" {
    return 0
  }
  if change.kind == "expected_changed" ||
    change.kind == "input_and_expected_changed" {
    return 1
  }
  2
}

///|
fn field_diff(
  old : Json?,
  new : Json?,
  path : String,
  rows : Array[String],
  depth : Int32,
) -> Unit {
  if rows.length() >= 20 || old.map(canonical) == new.map(canonical) {
    return
  }
  if depth < 32 {
    match (old, new) {
      (Some(Object(a)), Some(Object(b))) => {
        let keys : Map[String, Bool] = Map([])
        for k, _ in a {
          keys[k] = true
        }
        for k, _ in b {
          keys[k] = true
        }
        let sorted = keys.keys().to_array()
        sorted.sort_by(lexical_compare)
        for key in sorted {
          field_diff(
            a.get(key),
            b.get(key),
            path + "/" + pointer_escape(key),
            rows,
            depth + 1,
          )
        }
        return
      }
      (Some(Array(a)), Some(Array(b))) => {
        for i in 0..<a.length().max(b.length()) {
          if rows.length() >= 20 {
            break
          }
          field_diff(
            a.get(i),
            b.get(i),
            path + "/" + i.to_string(),
            rows,
            depth + 1,
          )
        }
        return
      }
      _ => ()
    }
  }
  rows.push(
    "| " + code(path) + " | " + cell(old).0 + " | " + cell(new).0 + " |\n",
  )
}

///|
/// Render an escaped, deterministic Markdown report suitable for a pull request.
pub fn Report::to_markdown(self : Report) -> String {
  let out = StringBuilder()
  out.write_string("# MoonPortSync · " + code(self.name) + "\n\n")
  out.write_string(
    "上游版本：" +
    code(self.old.version) +
    " → " +
    code(self.new.version) +
    "\n\n",
  )
  out.write_string(
    "| 旧版用例 | 新版用例 | 行为变化 | 配对待定 | 未变化 | 诊断 |\n| ---: | ---: | ---: | ---: | ---: | ---: |\n",
  )
  out.write_string(
    "| \{self.old_count} | \{self.new_count} | \{self.changes.length()} | \{self.candidates.length()} | \{self.unchanged} | \{self.diagnostics.length()} |\n\n",
  )
  out.write_string(
    "此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。\n\n",
  )
  if self.changes.is_empty() {
    out.write_string(
      "**0 项可确定的行为变化。** 请同时检查诊断；存在歧义时不能判定已同步。\n\n",
    )
  }
  out.write_string(
    if self.needs_review() {
      "**状态：需要复核。**\n\n"
    } else {
      "**状态：无未解决的复核项（不代表实际测试已执行）。**\n\n"
    },
  )
  if !self.diagnostics.is_empty() {
    out.write_string("## 优先处理：提取与本地证据诊断\n\n")
    for diagnostic in self.diagnostics {
      out.write_string(
        "- [ ] " + code(diagnostic.code) + " " + code(diagnostic.message) + "\n",
      )
      for location in diagnostic.locations {
        out.write_string("  - " + code(location) + "\n")
      }
    }
    out.write_string("\n")
  }
  let ordered = self.changes.copy()
  ordered.sort_by((a, b) => {
    let r = risk(a) - risk(b)
    if r == 0 {
      lexical_compare(a.id, b.id)
    } else {
      r
    }
  })
  for candidate in self.candidates {
    ordered.push(candidate)
  }
  for change in ordered {
    out.write_string(
      "## " + code(change.kind) + " · " + code(change.id) + "\n\n",
    )
    out.write_string(
      "| 证据 | 旧上游 | 新上游 |\n| --- | --- | --- |\n",
    )
    let old_input = change.old.map(c => c.input)
    let new_input = change.new.map(c => c.input)
    let old_expected = change.old.map(c => c.expected)
    let new_expected = change.new.map(c => c.expected)
    let rows : Array[String] = []
    field_diff(old_input, new_input, "/input", rows, 0)
    field_diff(old_expected, new_expected, "/expected", rows, 0)
    let (old_input_cell, old_input_cut) = cell(old_input)
    let (new_input_cell, new_input_cut) = cell(new_input)
    let (old_expected_cell, old_expected_cut) = cell(old_expected)
    let (new_expected_cell, new_expected_cut) = cell(new_expected)
    out.write_string(
      "| 输入 | " + old_input_cell + " | " + new_input_cell + " |\n",
    )
    out.write_string(
      "| 预期 | " + old_expected_cell + " | " + new_expected_cell + " |\n",
    )
    out.write_string(
      "| 位置 | " +
      code(change.old.map(c => c.location).unwrap_or("—")) +
      " | " +
      code(change.new.map(c => c.location).unwrap_or("—")) +
      " |\n\n",
    )
    if !rows.is_empty() {
      out.write_string(
        "字段变化摘要（最多 20 项；数组按下标比较）：\n\n| 路径 | 旧值 | 新值 |\n| --- | --- | --- |\n" +
        rows.join("") +
        "\n",
      )
    }
    if old_input_cut || new_input_cut || old_expected_cut || new_expected_cut {
      out.write_string(
        "<details><summary>展开完整输入与预期</summary>\n\n",
      )
      for
        (label, value) in [
          ("旧输入", old_input),
          ("新输入", new_input),
          ("旧预期", old_expected),
          ("新预期", new_expected),
        ] {
        if value is Some(v) {
          out.write_string(
            label + "<pre>" + html(v.stringify(indent=2)) + "</pre>\n\n",
          )
        }
      }
      out.write_string("</details>\n\n")
    }
    if change.mapping is Some(record) {
      out.write_string(
        "本地位置：" +
        code(record.location.unwrap_or("未提供")) +
        "；已核对版本：" +
        code(record.reviewed_version.unwrap_or("未记录")) +
        "；本地预期：" +
        cell(record.expected).0 +
        "\n\n",
      )
      if record.skip_reason is Some(reason) {
        out.write_string("跳过理由：" + code(reason) + "\n\n")
      }
    }
    out.write_string(
      (if resolved(change.local_status) { "- [x] " } else { "- [ ] " }) +
      status_text(change.local_status) +
      "。\n\n",
    )
  }
  out.to_string().trim_end(chars="\n").to_owned() + "\n"
}

///|
/// Machine-readable report; schema_version identifies the output contract.
pub fn Report::to_json_string(self : Report) -> String {
  @json.to_json(self).stringify(indent=2) + "\n"
}
