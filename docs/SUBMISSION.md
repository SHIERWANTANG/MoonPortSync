# MoonPortSync · 一页参赛说明

**开发者工具 · MoonBit**　适用于把其他语言的库移植到 MoonBit、还要持续跟进原项目更新的维护者。[下载一页项目说明 PDF](MoonPortSync-brief.pdf)

## 本地测试都通过了，为什么还需要它？

演示中有一条日期测试。原库 v1.0 接受 `2026-2-9`，MoonBit 移植版也写了一条测试来确认这个行为。到了 v1.1，原库要求月和日补零，同一个输入应该被拒绝。本地四个测试依然全部通过，因为其中那条日期测试还在检查“应该接受”。

MoonPortSync 把原库两版 JSON 测试逐条比较，再对照维护者登记的本地预期和测试位置。报告会把这条日期用例的三个结果列在一起：**旧版接受，新版拒绝，本地仍按接受来测**。维护者可以直接打开对应的测试，检查解析器和断言，改好后重跑，并记下已核对的版本。[日期报告](../examples/demo/report.md) · [对应的本地测试](../examples/demo/local_port/date_test.mbt#L4)

## 怎么验证这个作品

在装好 MoonBit 工具链和 Node.js 的电脑上，从仓库根目录依次运行：

```sh
moon test examples/demo/local_port
moon run cmd/main -- --config examples/demo/config.json
```

第一条运行移植库本身的测试，结果为 4 项通过。第二条列出原库的 6 处测试变化，其中包括上面的日期，也包括一条需要重新考虑跳过理由的时区用例。评委可以直接阅读已生成的报告，也可以换一套配置，拿相同的工具比较真实开源项目。[运行与接入说明](../README.md) · [现场演示步骤](DEMO.md)

## 放到真实项目里，能省下哪些工作？

- **从大量用例中找到需要看的几条。** JSON Schema 的两版 draft7 测试目录各有 882 条记录，报告列出 1 条新增和 1 条删除。另外有 4 条重复标识提示，附有各自的位置，供维护者核对。[完整目录报告](../examples/json-schema-directory/report.md)
- **即使用例名字不可靠，也能核对预期。** 历史 JSON Patch 样本用原文档和补丁操作来识别同一用例。工具找到一次预期从报错改为成功的变化，并指出两版中共 18 条记录缺少比较所需的字段。[JSON Patch 报告](../examples/json-patch/report.md)
- **少看无关改动。** 比较时保留数组顺序，忽略排版和对象键顺序，按精确十进制数值比较数字。只改变这些写法的示例报告为 0 处变化。[排版对照](../examples/formatting/report.md)

## 实现与交付

用例提取、比较和报告生成由 MoonBit 实现，命令行通过 Node.js 访问文件。输出可以是给评审阅读的 Markdown，也可以是供程序读取的 JSON。项目附核心库、命令行、六套示例与自动化测试。AI 参与了设计、实现、测试和文档整理。代码采用 MIT 许可，公开测试数据的版本和授权另有记录。[架构](ARCHITECTURE.md) · [验证记录](VALIDATION.md) · [数据来源与许可](../THIRD_PARTY_NOTICES.md)
