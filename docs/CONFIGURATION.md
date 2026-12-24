# 配置参考

本文介绍 `--config` 测试同步模式。直接比较接口返回值、配置文件或两份表格时，见[工作台与命令行指南](STUDIO.md)。

## 第一次接入

先用一条用例试跑。把 `my-port` 文件夹建在 MoonPortSync 仓库旁边，在里面新建以下三个文件。这里的 `id` 是跨版本保持一致的用例编号，`input` 是传给程序的值，`expected` 是这版测试要求程序返回的结果。

**1. 旧版数据 `old.json`**　旧版接受不补零的日期。

```json
[
  { "id": "date/non-padded", "input": "2026-2-9", "expected": true }
]
```

**2. 新版数据 `new.json`**　输入保持相同，新版要求拒绝这个日期。

```json
[
  { "id": "date/non-padded", "input": "2026-2-9", "expected": false }
]
```

**3. 比较配置 `config.json`**　`/*` 选中数组里的每条用例。默认字段名就是上面的 `id`、`input` 和 `expected`。

```json
{
  "name": "my-port",
  "old": { "file": "old.json", "version": "v1.0" },
  "new": { "file": "new.json", "version": "v1.1" },
  "extract": { "cases": "/*" }
}
```

回到 **MoonPortSync 仓库根目录**运行下面的命令。

```sh
moon run cmd/main -- --config ../my-port/config.json --output ../my-port/report.md
```

打开 `my-port/report.md`。报告会列出一条 `expected_changed`，显示 `date/non-padded` 的预期从 `true` 变为 `false`。现在可以把两份示例换成自己的数据。如果用例放在子目录、对象或分组里，参照下面的[提取规则](#提取规则)修改配置。

## 关联本地测试（可选）

如果还想知道哪条变化对应自己的哪个测试，在 `config.json` 的 `"extract"` 行上方加入 `"local": "local.json",`，然后在 MoonPortSync 仓库根目录运行下面的命令。

```sh
moon run cmd/main -- --config ../my-port/config.json --init-local --output ../my-port/local.json
```

这条命令根据新版用例生成一份待核对的清单，每条记录的初始状态都是 `pending`。按[本地清单](#本地清单)的示例填入实际测试位置和已核对的结果，再执行前面的比较命令，报告就能把两版用例与本地记录放在一起。以后升级原库时，保留这份清单，更新 `old` 和 `new` 即可。

生成清单时必须填写旧版的路径和版本，但只读取新版数据。新版用例中如果有重复编号或缺字段，先根据提示修正数据或提取规则。已有的本地清单受到防覆盖保护。

**路径从哪里算起？** 配置里的输入文件和本地清单，相对于 `config.json` 所在目录。命令行的 `--config` 和 `--output` 相对于运行命令的目录。省略 `--output` 会把报告直接显示在终端。

## 顶层字段

| 字段 | 填写内容 |
| --- | --- |
| `name` | 显示在报告开头的名称 |
| `old`、`new` | 各含 `file`（文件或目录）和 `version`（自填的版本标识，如标签或提交号） |
| `local` | 可选，本地清单的文件路径。省略时按空清单比较 |
| `extract` | 告诉工具怎么从两版 JSON 中找到用例，至少要填 `cases` |

输入文件使用 UTF-8 JSON。单文件上限为 32 MiB。目录会递归读取所有 `.json`，每个目录快照最多 4096 个文件、合计 128 MiB，按相对路径排序。空目录算空快照。目录内遇到符号链接或 junction 会报错。输出应放在已有的父目录中、快照目录之外，配置和输入文件也受防覆盖保护，包括指向同一文件的硬链接。

## 提取规则

| 字段 | 默认值 | 在哪里找什么 |
| --- | --- | --- |
| `groups` | `""` | 找到用例分组，默认整个文档是一组 |
| `cases` | 必填 | 在每组内找到用例，如 `/*` 选中数组每一项 |
| `group_id`、`id` | `[]`、`["/id"]` | 依次从组和用例取值，合成用于配对的 ID |
| `group_input`、`input` | `[]`、`["/input"]` | 取出输入，列出的字段都要存在 |
| `expected` | `["/expected"]` | 取出预期，至少一个字段存在，值可以是 `null` |

**怎样写路径。** 路径使用 JSON Pointer。`/schema` 取对象中的 `schema`，`/0` 和 `/1` 分别取数组的前两项。空字符串取当前节点，`/` 取名为空的键，`~1` 和 `~0` 分别代表键名里的 `/` 和 `~`。数组下标从 0 开始，不能写成 `01`。`groups` 和 `cases` 里的完整路径段 `*` 遍历数组元素或对象值，如 `/tests/*`。这两个选择器不支持递归下降、谓词或选择名为 `*` 的单个对象键。其他字段路径里的星号按字面量读取。

**怎样跨版本找到同一条用例。** 优先选两版都稳定的 ID。如果不同文件都从 `case-1` 开始编号，可以写 `"id": ["$file", "/id"]`。`$file` 是目录内的相对文件名，分隔符为 `/`。单文件的 `$file` 为空，不能用作 ID。对象还可用 `$key` 取所选节点的直接键名，或用 `$group_key` 取所在组的键名。从数组里选出的元素没有对象键名。[对象分组、目录和元组示例](../examples/structured/config.json)

ID 至少包含一个部分，每部分可以是任意 JSON 值，但必须存在且不能是空字符串。工具把各部分依次编码成数组，因此字符串 `"1"` 和数字 `1` 可区分。完整 ID 重复时会报告所在位置，暂停比较这个 ID。JSON Patch 示例用输入文档和操作组成 ID，可以追踪相同输入的预期变化。采用这种 ID 时，修改输入可能表现为删除和新增。[JSON Patch 配置](../examples/json-patch/config.json)

**本地清单里要填什么输入和预期。** 只选一个字段时使用原值。配置多个字段时，以路径为键保存所有存在的值。例如 `"expected": ["/expected", "/error"]` 会得到 `{"/error":"invalid input"}` 或带两个键的对象。错误文案变化也会触发比较。配置了 `group_input` 后，输入写成 `{"group": …, "case": …}`，其中 `case` 在 `input: []` 时省略。组和用例合起来必须至少有一个输入字段。

## 本地清单

清单是 JSON 数组。如果已经按 v1.1 修好并运行过日期测试，可以像下面这样登记。实际使用时填写自己核对过的值和位置。

```json
[
  {
    "id": "date/non-padded",
    "status": "ported",
    "location": "local_port/date_test.mbt:4",
    "reviewed_version": "v1.1",
    "input": "2026-2-9",
    "expected": false
  }
]
```

| `status` | 何时使用、需要填什么 |
| --- | --- |
| `pending` | 还没核对。预填的新版值可留作参考 |
| `ported` | 已运行本地测试。填测试位置 `location`、新版 `reviewed_version`，并登记与新版一致的 `input` 和 `expected` |
| `skipped` | 核对后仍决定跳过。填理由 `skip_reason`、新版版本号、与新版一致的输入和预期，并在 `content` 保存新版完整用例 |
| `removed` | 上游已删除，已决定本地如何处理。填写新版版本号 |

`location` 由维护者填写。工具按原文显示这个位置。`reviewed_version` 必须和 `new.version` 的文本完全一致。`content` 指原始用例节点本身。`ported`、`removed` 不接受 `skip_reason`。

字符串 ID 可简写为 `"date/non-padded"`，多个部分写为数组，如 `["group A", "case B"]`。如果上游 ID 值本身是数组，把它作为一个部分再包一层。缺字段和明确的 `null` 有区别，输入与预期应使用提取后的形状。

旧清单可以省略 `status`，这时至少要填 `location` 或 `skip_reason`。升级后要把变化标为已确认，应改用上表中的显式状态。上游没有变化时，已有本地记录的预期、版本和显式状态也会接受检查。没有登记的未变化用例不会逐条出现在报告里。

## 输出与退出码

默认输出 Markdown。诊断排在前面，其后是已过期的本地预期、需要重新核对的跳过理由、其他待办及已确认的变化，最后列出暂时无法配对的用例。同等优先级按 ID 排序。每个变化最多展示 20 项字段差异，数组按下标比较。表格中的长值预览保留前 240 个 Unicode 码点，其余用省略号表示。完整输入和预期可在展开区域或 JSON 输出中查看。

加 `--format json` 可获得 `schema_version: "2"` 的机器可读报告。消费 v1 格式的程序需要适配 `candidates` 和新的退出条件。报告包含旧、新快照信息及原始选中数 `old_count/new_count`，另有成功配对且行为未变的条数 `unchanged`。用例记录保留原始 `content`。可选字段缺省时省略，明确的 `null` 保留。报告不写入当前时间。

| JSON 字段 | 如何解读 |
| --- | --- |
| `changes` | 确定的变化。类型为 `added`、`removed`、`input_changed`、`expected_changed` 或 `input_and_expected_changed`。已核对的变化仍保留 |
| `candidates` | 一侧缺 ID 或选择器分支缺失时，另一侧单独出现的记录可能只是没配上。先处理原因，再判断它是否真的新增或删除。即使同一快照的其他文件完好，其中的单边记录也可能列在这里 |
| `diagnostics` | 提取或本地清单的问题。按所列位置检查数据或配置。已知 ID 的用例缺少输入或预期，只阻止该 ID 自动配对 |

变化的 `local_status` 中，`ported_confirmed`、`skip_confirmed`、`removal_confirmed` 表示这一条已核对。旧记录的 `record_matches` 仅表示预期和版本匹配。候选的 `kind` 为 `candidate_added` 或 `candidate_removed`，状态为 `pairing_uncertain`。常见诊断有 `missing_id`、`selector_missing`、`invalid_case`、`duplicate_id`、`duplicate_mapping`、`local_mismatch`、`review_version`、`orphan_mapping`、`local_unconfirmed` 和 `skip_content_changed`。

在 CI 中，先用 `moon build --target js --release` 编译，再用 Node.js 直接运行入口。这样可以用退出码区分需要复核和命令出错。

```sh
node _build/js/release/build/cmd/main/main.js --config ../my-port/config.json --fail-on-review
```

| 退出码 | 含义 |
| --- | --- |
| `0` | 命令完成。开启 `--fail-on-review` 时，表示没有未解决的复核项 |
| `1` | 开启 `--fail-on-review` 后，仍有待核对变化、候选或诊断 |
| `2` | 参数、配置、JSON 或文件读写出错。例如输入含重复对象键、输出试图覆盖输入，或初始化时无法提取完整清单 |

`--init-local` 和 `--fail-on-review` 分别用于生成清单和检查升级，不能一起使用。
