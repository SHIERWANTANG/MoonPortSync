# 三分钟演示

演示前在项目根目录执行 `moon run --target wasm scripts/verify.mbtx`。所有数据已经随项目提供，现场无需访问上游仓库。

## 0:00–0:40 问题

说明：“移植库测试全绿，不代表跟上了最新上游。我的工具跟踪的是用例证据变化。”

```sh
moon test examples/demo/local_port
```

展示四项通过。这是保留旧行为的玩具日期解析器，明确说它是自编演示，而不是某个真实库的漏洞。

## 0:40–1:30 发现差异

```sh
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

打开 `report.md`，定位 `date/non-padded`：输入没有变，旧预期和本地预期都是 true，新预期是 false。再展示 `date/name-only`，解释没有本地预期时只能提示核对；展示 `date/timezone`，解释旧跳过理由需要重审。

## 1:30–2:10 排除误报

```sh
moon run cmd/main -- --config examples/formatting/config.json --fail-on-review
```

展示 0 变更、0 诊断。说明对象键顺序、排版与等值十进制写法不影响判断，数组顺序仍保留。可补充大整数精度问题由 MoonBit 规范化实现处理。

## 2:10–2:50 真实复用

打开 `examples/json-schema/report.md` 与 `examples/json-patch/report.md`。两套结构不同的数据使用同一实现，只更改配置。重点展示 JSON Patch 的真实历史修改，以及没有被静默忽略的 18 条缺字段诊断。它不是“自动证明移植正确”，而是为升级 PR 提供复核证据。

## 2:50–3:00 收尾

展示 JS/Wasm 各 45 项测试与端到端验收。打开目录示例报告，展示完整历史目录每版 882 条记录及重复身份诊断。评审可从仓库首页进入相同的示例和验收记录。[目录示例报告](../examples/json-schema-directory/report.md) · [项目 README](../README.md)

加长演示可运行 `--config examples/structured/config.json --init-local --output local.pending.json`，展示预填内容仍为 pending。解释只有实际核对输入、预期、测试位置和新版本后才可改为 ported；门禁通过后，报告仍保留上游变更。不要在台上把预填模板说成完成移植。

可能被问到：

- **为什么不直接 diff？** 文本 diff 会显示排版噪声，难以核对本地映射和跳过理由。这里比较明确配置的输入与预期，并保留定位。
- **没有稳定 ID 怎么办？** 配置显式组合身份；不可靠情况进入诊断。内容型 ID 的输入改变会变成新增/删除，已在文档披露。
- **能保证所有断言已更新吗？** 不能。维护者记录与实际代码分开；工具输出待办，维护者还需检查并运行测试。
