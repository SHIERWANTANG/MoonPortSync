# 验证记录

本地验收日期：2026-11-29。环境：Windows（含中文工作目录）、Node.js 24.19.0、moon 0.1.20261126 / moonc v1.0.0-rc1+3c0520448。未运行远端 GitHub Actions，不将待运行的 CI 算作已通过。

## 自动化验证

| 检查 | 结果 |
| --- | --- |
| `moon check --deny-warn` | 通过，零警告 |
| `moon test --deny-warn` | JS 目标 31/31 |
| `moon test --target wasm --deny-warn` | Wasm 目标 31/31 |
| `scripts/verify.mbtx` | 真实 CLI 端到端通过 |

31 项中有 24 项核心/文档测试、3 项参数测试、4 项玩具移植测试。覆盖差异类型、JSON 等价、数组顺序、精确大整数、极大/极小指数、重复键与 ID、缺失字段、JSON null、组合身份、JSON Pointer 转义、组级输入、跳过失效、本地映射歧义、孤立映射及 Markdown 注入字符。

端到端脚本单独启动编译后的 Node 程序，断言退出码 0/1/2、机器可读 JSON、4 份完整 Markdown 报告与已保存结果一致，并检查帮助、版本、非法参数、缺文件、非法 JSON/UTF-8、输出父目录错误、覆盖输入保护、重复写报告和从不同执行目录解析配置相对路径。

## 独立对照真实提交

### JSON Schema

[真实提交 71f55b36](https://github.com/json-schema-org/JSON-Schema-Test-Suite/commit/71f55b36be0d404804023b433f745e46af07b1ae) 在 draft7 的 `type.json` 中加入 `a float with zero fractional part is an integer`。旧 78、新 79 个用例；工具报告恰好 1 条新增、78 个未变、0 诊断。证据为新文件 `/0/tests/1`。与该文件 Git diff 一致。

### JSON Patch

[真实提交 a27a73cc](https://github.com/json-patch/json-patch-tests/commit/a27a73cc6269f1d9277459bf1b8d2e0595945f86) 修改 `tests.json` 第 6 条记录：`doc={"foo":null}`，相同 `add /foo = 1` 操作，预期从错误改为 `{"foo":1}`。工具以 `doc + patch` 组合身份配对，命中恰好 1 条 `expected_changed`，位置为两版 `/5`。该提交还改了描述文字，内容型身份仍能配对。

两版各 51 条原始记录，41 个行为未变、1 个预期改变、9 条无法完整提取。每版 7 条缺少显式 `expected/error`、2 条没有 `doc`；因此报告共 18 条诊断。工具不擅自推断“没有 expected 就应当返回原文档”。这里报告的是元数据不足，不判定上游测试错误。

首版选择早期历史提交用于复现实质预期变化；并非声称现代 JSON Patch 仍有此问题。该套件更新版本包含刻意构造的重复 `op` 对象键，本工具会拒绝此类文件；这种原始多键文本不能无损表示为普通 JSON Map，须由上游以字符串等形式导出后再比较。

## 命中与误报边界

自编日期示例预先约定 6 条变更：新增 1、删除 1、输入改变 1、只改预期 2、输入与预期同时改变 1；工具全部命中，排版项未误报。独立排版对照为 0 变更、0 诊断。

真实提交的可比较变更与 Git diff 相符。这仅说明这两组样本上的结果，不是通用准确率评估。JSON Patch 的错误文本是被选择的预期字段，因此纯错误文案变化也会触发复核；是否构成实际语义改变由维护者判断。缺少稳定 ID、使用内容身份和缺字段会降低可确定配对的数量，这是显式诊断，不用全绿掩盖。
