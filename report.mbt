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
fn cell(value : Json?) -> String {
  match value {
    Some(v) => code(v.stringify())
    None => "—"
  }
}

///|
fn status_text(status : String) -> String {
  match status {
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
    "| 旧版用例 | 新版用例 | 行为变化 | 未变化 | 诊断 |\n| ---: | ---: | ---: | ---: | ---: |\n",
  )
  out.write_string(
    "| \{self.old_count} | \{self.new_count} | \{self.changes.length()} | \{self.unchanged} | \{self.diagnostics.length()} |\n\n",
  )
  out.write_string(
    "此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。\n\n",
  )
  if self.changes.is_empty() {
    out.write_string(
      "**0 项可确定的行为变化。** 请同时检查诊断；存在歧义时不能判定已同步。\n\n",
    )
  }
  for change in self.changes {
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
    out.write_string(
      "| 输入 | " + cell(old_input) + " | " + cell(new_input) + " |\n",
    )
    out.write_string(
      "| 预期 | " + cell(old_expected) + " | " + cell(new_expected) + " |\n",
    )
    out.write_string(
      "| 位置 | " +
      code(change.old.map(c => c.location).unwrap_or("—")) +
      " | " +
      code(change.new.map(c => c.location).unwrap_or("—")) +
      " |\n\n",
    )
    if change.mapping is Some(record) {
      out.write_string(
        "本地位置：" +
        code(record.location.unwrap_or("未提供")) +
        "；已核对版本：" +
        code(record.reviewed_version.unwrap_or("未记录")) +
        "；本地预期：" +
        cell(record.expected) +
        "\n\n",
      )
      if record.skip_reason is Some(reason) {
        out.write_string("跳过理由：" + code(reason) + "\n\n")
      }
    }
    out.write_string("- [ ] " + status_text(change.local_status) + "。\n\n")
  }
  if !self.diagnostics.is_empty() {
    out.write_string("## 需要人工复核的诊断\n\n")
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
  out.to_string().trim_end(chars="\n").to_owned() + "\n"
}

///|
/// Machine-readable report; schema_version identifies the output contract.
pub fn Report::to_json_string(self : Report) -> String {
  @json.to_json(self).stringify(indent=2) + "\n"
}
