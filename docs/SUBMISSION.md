# MoonPortSync 项目申报书

**2026 年 12 月 MoonBit 黑客松 · 开发者工具**

申报账号 `SHIERWANTANG`　｜　软件版本 `v0.2.2`　｜　MIT 开源

MoonPortSync 帮助把开源库移植到 MoonBit 的开发者跟进原库的测试变化。维护者提供原库新旧两版 JSON 测试数据和一份配置，就能得到一份报告，看出该补哪些测试、哪些旧测试需要重新核对。名称里的 **Moon** 取自 MoonBit，**Port** 指软件移植，**Sync** 指让移植版的测试跟上原库的规则。[一页申报书（PDF）](MoonPortSync-brief.pdf)

## 为什么需要这个工具

原库升级后，即使移植版的测试全部通过，维护者仍要逐项核对这些测试是否符合新版的要求。仓库里的日期示例可以复现这个问题。下表对照的是同一个输入 `2026-2-9`。

| 原库 v1.0 | 原库 v1.1 | 本地移植版 |
| --- | --- | --- |
| 接受这个日期 | 要求拒绝这个日期 | 测试仍要求接受，4 项本地测试全部通过 |

报告把旧预期、新预期和维护者登记的测试位置放在同一条记录里。打开 `local_port/date_test.mbt` 第 4 行，就能找到仍要求接受该日期的测试。维护者可以据此修改测试和实现，重新运行测试，再登记已核对的版本。[日期报告](../examples/demo/report.md) · [对应的本地测试](../examples/demo/local_port/date_test.mbt#L4)

## 项目交付了什么

**命令行工具。** 配置文件指定旧版、新版的 JSON 文件或目录，以及哪些字段代表用例编号、输入和预期结果。工具按编号配对，即使用例顺序改变也能识别同一条测试。它列出新增、删除、输入变化和预期变化。遇到重复编号或缺少必要字段，会标出对应记录，请维护者核对。默认生成方便阅读的 Markdown 报告，也能输出 JSON，供其他程序处理。

**MoonBit 比较库。** 提取用例、跨版本比较和生成报告均由 MoonBit 实现。开发者可以在自己的程序里调用 `compare_texts` 或 `compare_files`，得到同样的比较结果。命令行通过 Node.js 读写文件。[接入自己的测试数据](CONFIGURATION.md#第一次接入) · [库调用示例](../sync_test.mbt#L7)

本地测试清单按需提供。维护者可以登记文件位置、核对版本和跳过原因。原库改动了曾经跳过的用例时，报告也会带出原来的理由，让维护者判断这条测试是否该恢复。[本地清单格式](CONFIGURATION.md#本地清单)

## 已完成的验证

| 验证材料 | 可以核对的结果 |
| --- | --- |
| JSON Schema 的两版完整 draft7 测试目录 | 两版各有 882 条记录。总数相同，但一条用例被删除，另一条被新增。报告分别给出位置，并单列 4 条编号重复的提示。[目录报告](../examples/json-schema-directory/report.md) |
| JSON Patch 的历史用例 | 对同一份文档执行同一个补丁操作，旧版预期报错，新版预期成功并得到 `{"foo":1}`。报告定位到两份文件的第 6 条记录。[用例报告](../examples/json-patch/report.md) |
| 自动化测试 | JavaScript 和 WebAssembly 两个目标各通过 46 项测试。端到端检查逐一比对了随仓库提供的 6 份示例报告。[验证记录](VALIDATION.md) |

项目始于 11 月。12 月完善了首次生成本地测试清单的流程，维护者只准备好新版数据就可以先建清单。本期还改进了长文本在报告中的显示，并发布了可直接复制运行的接入示例。AI 参与了设计、编码、测试和文档整理。[版本记录](../CHANGELOG.md) · [示例数据来源与许可](../THIRD_PARTY_NOTICES.md)

## 如何验收

安装 MoonBit 工具链和 Node.js 22 或以上版本，在源码中含有 `moon.mod` 的目录运行下面这条命令。

```sh
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

打开当前目录的 `report.md`，应看到 6 处变化。第一条是日期 `2026-2-9` 的预期从接受变为拒绝。要复核本地测试仍按旧规则通过，可以在同一目录运行 `moon test examples/demo/local_port`。[源码下载](https://github.com/SHIERWANTANG/MoonPortSync/archive/refs/tags/v0.2.2.zip) · [演示步骤](DEMO.md)
