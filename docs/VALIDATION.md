# 验证记录

本轮本地验收于 2026-12-01 完成。操作系统为 Windows，项目位于中文路径。使用 Node.js 24.19.0、moon 0.1.20261126 和 moonc v1.0.0-rc1+3c0520448。按提交版本查看 Linux 上的运行结果，可打开 [GitHub Actions 记录](https://github.com/SHIERWANTANG/MoonPortSync/actions)。

## 自动化验证

| 检查 | 结果 |
| --- | --- |
| `moon check --deny-warn` | 通过，零警告 |
| `moon test --deny-warn` | JS 目标 46/46 |
| `moon test --target wasm --deny-warn` | Wasm 目标 46/46 |
| `scripts/verify.mbtx` | 真实 CLI 端到端通过 |

46 项中有 39 项核心/文档测试、3 项参数测试、4 项玩具移植测试。覆盖差异类型、精确数字、重复键与 ID、缺字段、JSON null、对象键/组键/文件身份与元组、分支隔离、跨文件身份冲突、pending/ported/skipped/removed 生命周期、跳过元数据确认、本地审计、模板安全、长值 Unicode 字符截断及 Markdown 转义。

端到端脚本启动编译后的 Node 程序，检查退出码 0/1/2、JSON 输出，并逐字比对 6 份已保存的 Markdown 报告。首次接入时只准备新版快照即可生成待核对清单。再次写入同一份本地记录会被拒绝。脚本也覆盖 UTF-8、相对路径、报告重复写入、快照目录保护，以及确认前后的退出码。

Windows 上另行建立输入文件的 NTFS 硬链接，尝试将报告写到该别名；CLI 拒绝写入，输入前后 SHA-256 一致。该检查为本地手动命令验证，不冒充已在 Linux CI 运行。

## 独立对照真实提交

### JSON Schema

[真实提交 71f55b36](https://github.com/json-schema-org/JSON-Schema-Test-Suite/commit/71f55b36be0d404804023b433f745e46af07b1ae) 在 draft7 的 `type.json` 中加入 `a float with zero fractional part is an integer`。旧 78、新 79 个用例；工具报告恰好 1 条新增、78 个未变、0 诊断。证据为新文件 `/0/tests/1`。与该文件 Git diff 一致。

### JSON Patch

[真实提交 a27a73cc](https://github.com/json-patch/json-patch-tests/commit/a27a73cc6269f1d9277459bf1b8d2e0595945f86) 修改 `tests.json` 第 6 条记录：`doc={"foo":null}`，相同 `add /foo = 1` 操作，预期从错误改为 `{"foo":1}`。工具以 `doc + patch` 组合身份配对，命中恰好 1 条 `expected_changed`，位置为两版 `/5`。该提交还改了描述文字，内容型身份仍能配对。

两版各 51 条原始记录，41 个行为未变、1 个预期改变、9 条无法完整提取。每版 7 条缺少显式 `expected/error`、2 条没有 `doc`；因此报告共 18 条诊断。工具不擅自推断“没有 expected 就应当返回原文档”。这里报告的是元数据不足，不判定上游测试错误。

首版选择早期历史提交用于复现实质预期变化；并非声称现代 JSON Patch 仍有此问题。该套件更新版本包含刻意构造的重复 `op` 对象键，本工具会拒绝此类文件；这种原始多键文本不能无损表示为普通 JSON Map，须由上游以字符串等形式导出后再比较。

## 命中与误报边界

### 完整 JSON Schema draft7 目录

采用相同固定提交，读取全部 `tests/draft7`：旧版 57 个文件、新版 56 个，包含 optional/format 子目录；两边各 882 条原始记录。识别 optional/zeroTerminatedFloats.json 中 1 条删除和 type.json 中 1 条新增、877 个未变化身份。anyOf.json 中有两组重复身份，每版各 2 条诊断，合计 4 条；不按数组位置编造新 ID 来掩盖歧义。源数据由导入脚本逐个比较 Git blob hash，来源列表随示例交付。

真实数据上的 local.json 是明确标注的演示记录：schema 新增保持 pending，目录中删除由维护者声明已处理，patch 原跳过理由失效。它们展示维护流程，不是声称已实现真实 JSON Schema/JSON Patch 移植库。自编 structured 示例另外验证对象组名、元组和嵌套目录，3 → 4 条记录、2 条变化、0 诊断。

自编日期示例预先约定 6 条变更：新增 1、删除 1、输入改变 1、只改预期 2、输入与预期同时改变 1；工具全部命中，排版项未误报。独立排版对照为 0 变更、0 诊断。

## 可选：重新导入完整目录数据

正常演示和测试无需下载数据。需要独立核验原始 blob 时，可在项目根目录执行：

```sh
git clone https://github.com/json-schema-org/JSON-Schema-Test-Suite .repos/json-schema
moon run --target wasm scripts/import_schema_directory.mbtx
```

若已有该克隆，直接运行第二条。脚本从固定提交导出完整目录，并逐个比对 `git hash-object` 和提交中的 blob ID，输出来源清单；不会修改上游克隆。克隆目录不进入源码包。

真实提交的可比较变更与 Git diff 相符。这仅说明这两组样本上的结果，不是通用准确率评估。JSON Patch 的错误文本是被选择的预期字段，因此纯错误文案变化也会触发复核；是否构成实际语义改变由维护者判断。缺少稳定 ID、使用内容身份和缺字段会降低可确定配对的数量，这是显式诊断，不用全绿掩盖。
