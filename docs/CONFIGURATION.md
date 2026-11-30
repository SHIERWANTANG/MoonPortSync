# 配置参考

配置和所有快照必须为 UTF-8 JSON。CLI 单文件上限 32 MiB。未知配置键、空必填项、无效 JSON、重复对象键、找不到的选择器或无法读写的路径会退出 `2`。字段缺失或重复 ID 属于用例证据问题，进入报告诊断。

## 顶层字段

| 字段 | 必填 | 含义 |
| --- | --- | --- |
| `name` | 是 | 项目或比较名称 |
| `old` / `new` | 是 | `{ "file": "文件路径", "version": "版本标识" }` |
| `local` | 否 | 本地映射文件路径；省略等价于空数组 |
| `extract` | 是 | 两版共用的提取规则 |

文件路径相对于配置目录解析。版本是维护者提供的证据标签，工具不会访问 Git 自动验证版本。报告里的文件名保留配置中的写法；JSON Pointer 使用数组下标定位，不报告推测的源代码行号。

## 提取规则

| 字段 | 默认值 | 含义 |
| --- | --- | --- |
| `groups` | `""` | 组选择器；默认整个文档是一组 |
| `cases` | 无，必须提供 | 在每组内选择用例 |
| `group_id` | `[]` | 从组节点读取的 ID 组成部分 |
| `id` | `["/id"]` | 从用例读取的 ID 组成部分 |
| `group_input` | `[]` | 组级输入，例如 JSON Schema 的 `/schema` |
| `input` | `["/input"]` | 用例级输入字段，所有配置字段必须存在 |
| `expected` | `["/expected"]` | 预期字段；至少一个存在，允许 `null` |

路径使用 JSON Pointer：空字符串表示当前节点，`/` 表示空键，`~1` 表示 `/`，`~0` 表示 `~`。数组索引为 `0`、`1` 等，不接受 `01`。`groups` 与 `cases` 额外支持完整路径段 `*`，遍历数组元素或对象值。字段路径不解释通配符。首版选择器不支持递归下降、谓词、字面量星号键和自动重命名匹配。

ID 组成部分按 `group_id` 再 `id` 顺序编码成规范 JSON 数组，避免字符串拼接碰撞。每一部分可以是 JSON 值（包括对象、数组或 `null`），但必须存在，字符串不得为空。不同组可使用同名用例；完整组合重复时，该 ID 在两版间都停止自动比较。

只有一个字段时，输入/预期保留该字段的原始 JSON 值；配置多个字段时，以路径为键构成对象，缺失的可选预期字段省略。例如 `expected: ["/expected", "/error"]` 的提取结果可能是 `{"/error":"invalid input"}`。这是一组备选证据字段，不会自行将错误字符串转换成布尔结果。字段选择决定比较范围，错误消息的文字变化也会触发预期变化。

存在 `group_input` 时，输入为 `{"group": 组级投影, "case": 用例级投影}`；若 `input: []`，省略 `case`。这样组级 schema 改变不会被忽略。`group_id + id`、`group_input + input`、`expected` 分别都不能为空。

JSON Patch 示例用原始 `doc` 和 `patch` 作为内容型组合身份，以弥补历史数据缺少稳定名称的问题。这种配置能可靠识别相同输入的预期改变；输入改变会表现为新增/删除，而不是 `input_changed`。多个用例使用同一输入时会产生重复 ID 诊断。优先使用上游真正稳定的 ID。

## 本地映射

```json
[
  {
    "id": "date/non-padded",
    "location": "tests/date_test.mbt:12",
    "reviewed_version": "v1",
    "expected": true
  },
  {
    "id": ["group A", "case B"],
    "reviewed_version": "v1",
    "skip_reason": "目前尚不支持此编码"
  }
]
```

`id` 为字符串时，视为单个字符串 ID；为数组时，表示各组成部分。若上游 ID 自身是数组，需要再套一层数组。`location` 与 `skip_reason` 至少提供一个。`reviewed_version`、`expected` 均可省略；工具不会把缺少预期视为已经对齐。本地 `expected` 必须与提取后的预期形状一致，多预期字段需填写投影对象。

`reviewed_version` 是人工确认记录：实际检查测试并运行通过后，再更新该字段。即使本地记录预期等于新上游，内容变化仍保留待办。稳定用例若本地预期不同或核对版本不是新版本，也会给出诊断。没有提供映射的未变化用例不主动报告覆盖缺口；本工具不是覆盖率审计器。

## 输出契约

JSON 输出 `schema_version: "1"`，包括 `old/new`、原始选中记录数 `old_count/new_count`、成功配对且行为未变的 `unchanged`、`changes` 与 `diagnostics`。可选字段缺省时省略，明确的 JSON null 仍保留为 `null`。

`changes[].kind`：`added`、`removed`、`input_changed`、`expected_changed`、`input_and_expected_changed`。

`local_status`：`unmapped`、`stale_expectation`、`expectation_unknown`、`skip_invalidated`、`version_unreviewed`、`record_matches`、`removed_mapping`、`mapping_ambiguous`。这些是记录状态，不是实际测试的运行结果。

诊断包括 `missing_id`、`invalid_case`、`duplicate_id`、`duplicate_mapping`、`pairing_uncertain`、`local_mismatch`、`review_version`、`orphan_mapping` 和 `skip_content_changed`。缺少 ID 时，可能受影响的新增/删除会降为配对不确定，而不会生成确定性结论。对于已知 ID 的缺字段记录，仅阻止该 ID 配对。

报告排序使用 UTF-16 字典序。上游重排用例时内容比较结果不变，但证据指针随实际位置更新。输出无当前时间字段，可用于稳定快照测试。
