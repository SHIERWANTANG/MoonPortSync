# 配置参考

配置和所有快照必须为 UTF-8 JSON。CLI 单文件上限 32 MiB；每个目录最多 4096 个 JSON 文件、合计 128 MiB。未知配置键、空必填项、无效 JSON、重复对象键、非法选择器语法或无法读写的路径退出 `2`。字段缺失、重复 ID、选择器分支缺失进入报告诊断；启用复核门禁时退出 `1`。

## 顶层字段

| 字段 | 必填 | 含义 |
| --- | --- | --- |
| `name` | 是 | 项目或比较名称 |
| `old` / `new` | 是 | `{ "file": "文件或目录路径", "version": "版本标识" }` |
| `local` | 否 | 本地映射文件路径；省略等价于空数组 |
| `extract` | 是 | 两版共用的提取规则 |

文件路径相对于配置目录解析。版本是维护者提供的证据标签，工具不会访问 Git 自动验证版本。报告里的文件名保留配置中的写法；JSON Pointer 使用数组下标定位，不报告推测的源代码行号。

目录递归读取 `.json` 文件，按相对路径排序；不跟随目录内符号链接或 junction，遇到它们会报错。空目录表示空快照。输出不得位于任一快照目录内，即便目标尚不存在；也不得通过真实路径或硬链接覆盖输入。目录示例见 `examples/json-schema-directory`。目录名不自动成为 ID；需要文件隔离时显式在 `group_id` 或 `id` 中加入 `$file`。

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

字段引用另支持 `$key`（当前所选节点的直接对象属性名）、`$group_key`（所选组节点的直接对象属性名）、`$file`（目录中相对文件名，分隔符 `/`）。数组节点没有 `$key`，不会把不稳定下标当成身份。单文件模式 `$file` 为空，不能作为 ID 部分。`/0`、`/1` 可读取元组；`examples/structured` 展示文件名 + 对象组名 + 元组第一项构成的结构化 ID。`groups/cases` 本身仍只接受选择器，不接受这些字段引用。

选择器的某个分支缺失时保留 `selector_missing`，继续处理健康分支；受不完整提取影响的单边记录放入 `candidates`，不会被断言为新增/删除。当前不推断缺失记录属于哪个身份作用域，因此可能保守地把其他文件的单边记录也列为候选；清单和完整证据仍保留。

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

`id` 为字符串时，视为单个字符串 ID；为数组时，表示各组成部分。若上游 ID 自身是数组，需要再套一层数组。旧格式兼容：未填 `status` 时需提供 `location` 或 `skip_reason`，但不会清除变化的复核门禁。本地 `input/expected` 必须与提取后的形状一致，多字段需填写投影对象；明确的 `null` 与缺字段不同。

`status` 可为 `pending`、`ported`、`skipped`、`removed`。未知值报错，避免拼写错误被接受。

| 状态 | 清除该变化复核项的必要证据 |
| --- | --- |
| `pending` | 永不自动确认；允许无位置的占位记录 |
| `ported` | 非空 `location`、`reviewed_version` 等于新版本、`input` 和 `expected` 均等于新上游 |
| `skipped` | 非空 `skip_reason`、版本与输入/预期一致，且 `content` 等于新上游完整用例节点 |
| `removed` | 上游确已删除、`reviewed_version` 等于新版本；表示维护者已处理本地去留 |

`ported/removed` 不允许同时填写 `skip_reason`。`content` 是原始用例节点，不包含 JSON Pointer 或未选择的组级元数据。跳过理由是否合理仍由维护者判断；工具核对声明与证据是否一致，不自动运行测试。

实际检查并运行测试后，才能更新状态与版本。已确认项仍保留在 `changes`，Markdown 复选框标为已完成；`--fail-on-review` 只阻止未解决变化、候选配对及诊断。稳定用例仍审计预期、版本和显式状态。没有映射的未变化用例不主动报告覆盖缺口；本工具不是覆盖率审计器。

```sh
moon run cmd/main -- --config examples/structured/config.json --init-local --output local.pending.json
```

该命令从新快照生成 JSON 数组，预填 `id/input/expected/content`，所有状态为 `pending`，不伪造测试位置或已核对版本。存在提取诊断时拒绝生成不完整清单。不能与 `--fail-on-review` 同用；输出遵守同样的防覆盖规则，已有配置中的 `local` 也受保护。先生成新文件、核对，再把配置指向它。

## 输出契约

JSON 输出 `schema_version: "2"`，包括 `old/new`、原始选中记录数 `old_count/new_count`、成功配对且行为未变的 `unchanged`、`changes`、`candidates` 与 `diagnostics`。每个用例额外保留原始 `content`，便于复核跳过记录。可选字段缺省时省略，明确的 JSON null 仍保留为 `null`。消费 v1 的程序需适配候选数组和门禁新语义。

`changes[].kind`：`added`、`removed`、`input_changed`、`expected_changed`、`input_and_expected_changed`。

`local_status` 在原状态基础上增加 `pending`、`input_unreviewed`、`ported_confirmed`、`skip_confirmed`、`removal_confirmed`、`removal_unreviewed`。只有三个 `*_confirmed` 状态可解除该变化的复核项；旧 `record_matches` 只表示预期和版本文字一致。这些是记录状态，不是测试运行结果。

诊断包括 `missing_id`、`selector_missing`、`invalid_case`、`duplicate_id`、`duplicate_mapping`、`local_mismatch`、`review_version`、`orphan_mapping`、`local_unconfirmed` 和 `skip_content_changed`。`candidates[].kind` 为 `candidate_added/candidate_removed`，状态为 `pairing_uncertain`；不再为每个候选重复生成一条诊断。已知 ID 的缺字段记录仅阻止该 ID 配对。

JSON 数组按 ID 的 UTF-16 字典序稳定排序。Markdown 优先列出诊断、过期预期/跳过失效，其次其他待办，已确认变化靠后，最后为候选；同风险按 ID 排序。字段摘要最多 20 项，数组按下标比较；长值表格预览截断至约 240 个 UTF-16 单元，完整输入/预期保存在可展开区域和 JSON 输出中。上游重排会改变证据指针，但不改变内容比较结果。输出不含当前时间。
