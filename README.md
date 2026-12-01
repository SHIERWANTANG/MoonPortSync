# MoonPortSync

**本地测试全绿，上游预期却可能已经变了。**

MoonPortSync 是用 MoonBit 编写的移植测试同步检查器。它比较两个上游 JSON 测试快照，再对照本地用例映射与跳过理由，生成能贴进 GitHub PR 的证据报告。

```text
同一个用例：date/non-padded
相同输入：  "2026-2-9"
旧上游预期：true   →   新上游预期：false
本地记录：  true       结论：stale_expectation，待复核
```

当前 v0.2.0 包含核心库、CLI、多文件快照、对象键/元组提取、本地确认闭环、两套真实上游数据与参赛材料。本轮互评的核验和取舍见 [改进记录](docs/REVIEW_RESPONSE.md)，原始约定保存在 [PROJECT_BRIEF.md](docs/PROJECT_BRIEF.md)。

## 立即运行

需要 [MoonBit 官方工具链](https://www.moonbitlang.com/download) 与 Node.js 22 或更高版本。本项目实际验证环境为 Windows、Node.js 24.19.0、`moon 0.1.20261126`、`moonc v1.0.0-rc1+3c0520448`。无需 npm install，也没有 Mooncakes 外部依赖。安装后重开终端使 PATH 生效。

在本项目根目录执行：

```sh
moon run cmd/main -- --config examples/demo/config.json
```

报告会定位 `date/non-padded` 的旧、新预期、本地测试位置和上游 JSON Pointer，并列出跳过失效、只有名称映射、新增、删除及输入改变的用例。已生成的结果可直接查看：[演示报告](examples/demo/report.md)。

想看到“全绿仍可能过时”的完整过程：

```sh
moon test examples/demo/local_port
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

第一条运行 4 个保留旧预期的玩具移植测试，全部通过；第二条指出它们与新上游之间需要复核的差异。该日期解析器刻意简化，只用于演示。

## 能检查什么

- **行为差异**：新增、删除、输入变化、预期变化、输入与预期同时变化。
- **本地证据**：记录预期是否过时、是否缺少预期、核对版本是否更新、本地映射是否重复或悬空。
- **跳过失效**：已跳过用例的输入、预期或该用例的其他内容改变时提示重新核对。
- **配对风险**：重复 ID 保留全部位置；缺少字段和不可靠配对单独报告，不猜测覆盖情况。
- **状态闭环**：`pending/ported/skipped/removed` 明确区分；确认输入、预期与版本后解除该项复核门禁，保留变化证据。可用 `--init-local` 生成待核对清单。
- **结构适配**：文件或递归目录、对象键 `$key`、组键 `$group_key`、相对文件名 `$file`、元组 `/0` 与 `/1`。缺失分支隔离为诊断，候选新增/删除仍可见。
- **JSON 语义**：忽略对象字段顺序与排版，保留数组顺序；精确归一化十进制数，避免大整数被浮点舍入吞掉；拒绝重复对象键。

报告比较快照和维护者声明，不执行上游测试，不自动读取 MoonBit 测试代码，也不证明移植正确性。

## 六套可复现示例

| 示例 | 结果 | 用途 |
| --- | --- | --- |
| [demo](examples/demo/report.md) | 6 条变更、1 个未变化用例、0 诊断 | 自编演示，包括同名改预期与失效跳过 |
| [formatting](examples/formatting/report.md) | **0 变更、0 诊断** | 排版、字段顺序、等值数值写法的阴性对照 |
| [json-schema](examples/json-schema/report.md) | 78 → 79 个用例，1 条新增、0 诊断 | 分组结构，ID 由组名与用例描述组成 |
| [json-patch](examples/json-patch/report.md) | 51 → 51 条记录，1 条预期变化、18 诊断 | 平铺结构，复现真实历史上的“报错 → 成功”变更 |
| [structured](examples/structured/report.md) | 3 → 4 条记录，2 条变化、0 诊断 | 自编对象键、元组、嵌套目录示例 |
| [json-schema-directory](examples/json-schema-directory/report.md) | 57 → 56 个文件，各 882 条记录，2 条变化、4 诊断 | 完整历史 draft7 目录；保留上游重复身份诊断 |

JSON Patch 的 18 条诊断是两版中各 7 条缺少显式预期、2 条缺少输入/身份字段的记录，不是 18 个行为缺陷。详见 [验证报告](docs/VALIDATION.md)。两套真实测试集只更改配置，使用同一提取和比较实现。来源、固定提交及许可见 [第三方声明](THIRD_PARTY_NOTICES.md)。

真实数据上的 `local.json` 为本项目编写的演示映射，不代表公开项目的实际移植状态：JSON Schema 展示待移植与已确认删除；JSON Patch 展示跳过理由失效。上游 JSON 快照保持原样。

```sh
moon run cmd/main -- --config examples/formatting/config.json --fail-on-review
moon run cmd/main -- --config examples/json-schema/config.json
moon run cmd/main -- --config examples/json-patch/config.json
```

## 配置与输出

```json
{
  "name": "my-port",
  "old": {"file": "upstream-v1.json", "version": "v1"},
  "new": {"file": "upstream-v2.json", "version": "v2"},
  "local": "local.json",
  "extract": {
    "cases": "/*",
    "id": ["/id"],
    "input": ["/input"],
    "expected": ["/expected"]
  }
}
```

输入路径相对于配置文件所在目录；输出路径相对于执行目录。`local` 可省略。完整字段、复合 ID、分组和多预期规则见 [配置参考](docs/CONFIGURATION.md)。

```sh
moon run cmd/main -- --config examples/demo/config.json --format json --output report.json
moon build --target js --release
node _build/js/release/build/cmd/main/main.js --config examples/demo/config.json --fail-on-review
```

CLI 退出码：`0` 完成；`1` 启用 `--fail-on-review` 且仍有未确认变化、候选配对或诊断；`2` 配置、输入或 I/O 错误。已确认变化仍保留在报告中。JSON 契约已升级为 `schema_version: "2"`。`moon run` 可能把非零子进程退出码统一包装为 `1`；CI 如需区分 `1/2`，请直接运行编译后的 Node 入口。报告写到 stdout 或 `--output`，错误和文件写入提示写到 stderr。

## 开发与验收

```sh
moon fmt --check
moon check --deny-warn
moon test --deny-warn
moon test --target wasm --deny-warn
moon run --target wasm scripts/verify.mbtx
```

当前两个目标均通过 **45 项测试**，包含 38 项核心/文档测试、3 项参数测试和 4 项玩具移植测试。端到端验收额外核对六份完整报告、882 条目录数据、路径、UTF-8、覆盖保护、候选清单和确认生命周期的退出码。所有自动化均为 `.mbtx`；当前工具链使用带 `----` 的脚本 import frontmatter。

有意修改报告格式后运行 `moon run --target wasm scripts/refresh_reports.mbtx`，审查报告差异再验收。远端格式检查、双目标测试和端到端验收的结果可在 [GitHub Actions](https://github.com/SHIERWANTANG/MoonPortSync/actions) 查看。

## 实现与参赛材料

核心、提取器、CLI 参数处理和 Markdown/JSON 报告均由 MoonBit 实现。`cmd/main/host.mbt` 中的 JavaScript FFI 提供 Node 文件读写、目录遍历、路径与标准流接口。核心库可在 JS 和 Wasm 上测试；当前 CLI 仍运行于 Node.js，未声称提供原生独立二进制。

- [架构与边界](docs/ARCHITECTURE.md)
- [实施计划与交付状态](docs/IMPLEMENTATION_PLAN.md)
- [一页参赛说明](docs/SUBMISSION.md)
- [三分钟演示步骤](docs/DEMO.md)
- [贡献说明](CONTRIBUTING.md) 与 [变更记录](CHANGELOG.md)

项目源码采用 [MIT](LICENSE)。示例数据来源与许可详见 [第三方声明](THIRD_PARTY_NOTICES.md)。赛事安排以 [赛事官网](https://moonbitlang.github.io/Hackathon2026/) 公告为准。
