///|
/// Render the report or one directly usable merge artifact. The report JSON
/// intentionally excludes the rest of the document.
///
/// ```mbt check
/// test {
///   let r = @moonportsync.diff_data([1], [1.0])
///   assert_eq(r.render("patch"), "[]\n")
/// }
/// ```
pub fn DataReport::render(self : DataReport, format : String) -> String raise {
  let active = self.changes.filter(c => !c.ignored)
  let risks = active.filter(c => c.risk).length()
  let skipped = self.changes.length() - active.length()
  let json = match format {
    "json" =>
      Json::object({
        "schema_version": "data-1",
        "key": Json::string(self.key),
        "ignore": @json.to_json(self.ignore),
        "count": @json.to_json(active.length()),
        "risk_count": @json.to_json(risks),
        "selected_count": @json.to_json(self.patch.length()),
        "changes": @json.to_json(self.changes),
      })
    "merged" => self.merged
    "patch" => Json::array(self.patch)
    "undo" => Json::array(self.undo)
    "csv" => return merged_csv(self.merged, self.key)
    "markdown" => {
      let out = StringBuilder()
      out.write_string("# MoonPortSync · 数据变更报告\n\n")
      out.write_string(
        "\{active.length()} 项变更，\{risks} 项风险提示，已忽略 \{skipped} 项。本次合并采用 \{self.patch.length()} 项。\n\n",
      )
      if self.key != "" {
        out.write_string(
          "按主键 " +
          code(self.key) +
          " 对齐，路径相对每条记录。\n\n",
        )
      }
      if !self.ignore.is_empty() {
        out.write_string(
          "忽略规则 " + self.ignore.map(code).join("、") + "\n\n",
        )
      }
      out.write_string(
        "删除和类型变化标为风险，实际影响需结合使用方判断。表格长值只显示前 240 个字符。\n\n",
      )
      out.write_string(
        "| 主键 | 路径 | 变化 | 旧值 | 新值 | 合并选择 |\n| --- | --- | --- | --- | --- | --- |\n",
      )
      for c in self.changes {
        let kind = match c.kind {
          "removed" => "删除 ⚠"
          "type" => "类型变化 ⚠"
          "added" => "新增"
          _ => "修改"
        }
        let choice = if c.ignored {
          "忽略"
        } else if c.selected {
          "采用新版"
        } else {
          "保留旧版"
        }
        let path = if c.path == "" { "（整体）" } else { code(c.path) }
        let row = c.row.map(code).unwrap_or("—")
        out.write_string(
          "| \{row} | \{path} | \{kind} | \{cell(c.before).0} | \{cell(c.after).0} | \{choice} |\n",
        )
      }
      return out.to_string()
    }
    _ => raise Invalid("Unknown data format: " + format)
  }
  json.stringify(indent=2) + "\n"
}
