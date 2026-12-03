# MoonPortSync · JSON 测试用例对比工具

MoonPortSync 读入同一项目两个版本的 JSON 测试数据，生成一份变更报告，供 MoonBit 移植库的维护者在原库升级时查找需要补写或重新核对的本地测试。[下载一页 PDF](MoonPortSync-brief.pdf)

## 使用者交给它什么，会得到什么

用配置文件指定旧版和新版的测试文件或目录，以及哪些字段表示用例编号、输入和预期结果。工具按编号配对，在报告中列出新增、删除、输入或预期变化。维护者可以再提供一份本地清单，登记测试位置、已经核对的版本或跳过原因。

日期示例中，旧版原库接受 `2026-2-9`，新版要求拒绝。本地的那条测试依然要求接受。报告把这个变化和登记的测试位置放在一起，维护者就知道该回去核对哪个断言。[实际报告](../examples/demo/report.md) · [对应的测试](../examples/demo/local_port/date_test.mbt#L4)

## 怎么用

安装 MoonBit 工具链和 Node.js 22 或以上版本，解压源码，在包含 `moon.mod` 的目录运行下面这条命令。

```sh
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

打开 `report.md` 就能看到这套样例的 6 处变化。想在自己的工具里做相同的比较，可以直接调用 MoonBit 核心库的 `compare_texts` 或 `compare_files`。命令行也提供 JSON 输出，便于自动处理。[快速开始](../README.md) · [自己的数据如何接入](CONFIGURATION.md#第一次接入) · [库调用示例](../sync_test.mbt#L7)

## 验证与来源

JSON Schema 的两版 draft7 目录各有 882 条记录。工具识别出 1 条新增和 1 条删除，另列 4 条用例编号重复的提示。项目还附有 JSON Patch 的真实历史快照及其来源和许可。六套示例均可离线复现。[真实目录报告](../examples/json-schema-directory/report.md) · [验证记录](VALIDATION.md) · [数据来源](../THIRD_PARTY_NOTICES.md)

参赛方向为开发者工具。提取、比较与报告生成功能由 MoonBit 实现，命令行通过 Node.js 读写文件。项目采用 MIT 许可，AI 参与了设计、编码、测试和文档整理。
