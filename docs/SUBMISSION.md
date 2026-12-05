# MoonPortSync 项目申报书

2026 年 12 月 MoonBit 黑客松 · [下载一页 PDF](MoonPortSync-brief.pdf)

## 基本信息

- **项目名称**　MoonPortSync（移植库测试用例变更追踪工具）
- **参赛者**　SHIERWANTANG（GitHub ID）
- **联系方式**　由参赛者在报名表中填写
- **GitHub 仓库链接**　[https://github.com/SHIERWANTANG/MoonPortSync](https://github.com/SHIERWANTANG/MoonPortSync)
- **项目方向**　MoonBit 开发者工具 / 测试维护
- **是否为移植项目**　否。MoonPortSync 是原创开发者工具。

## 项目简介

开源库移植到 MoonBit 后，原库有时会修改一条测试的预期结果。此时，移植版按旧规则编写的测试仍可能全部通过。MoonPortSync 面向负责跟进原库版本的开发者，读取同一套 JSON 测试数据的旧版和新版，生成逐条变更报告。维护者可以据此补写测试，也可以提供本地测试清单，从报告直接查到需要核对的文件和行号。

## 核心功能范围

- **用例提取**　读取单个文件或整个测试目录。维护者在配置里指定用例编号、输入和预期结果，也可用分组名、文件名和多个字段组成稳定编号。
- **跨版本比较**　按编号配对，列出新增、删除、输入变化及预期变化，保留新旧值与原文件位置。用例顺序或对象字段顺序调整后仍能比较。
- **异常处理**　精确比较 JSON 十进制数值，区分相邻的大整数。遇到重复编号时列出全部位置。缺少编号时，将可能受影响的新增或删除标为待核对。
- **本地核对**　维护者可登记测试位置、已核对版本和跳过理由。报告标出仍沿用旧预期的测试，也提醒维护者重新检查内容已变的跳过项。
- **使用接口**　命令行生成 Markdown 或 JSON 报告，可在自动检查中标记未解决的复核项。MoonBit 程序可调用 `compare_texts` 或 `compare_files` 取得比较结果。
- **示例与测试**　提供 6 份可复现的示例报告。JavaScript 和 WebAssembly 各通过 46 项测试，覆盖用例配对、数字精度、缺失字段与报告生成。

## 移植或参考说明

- **实现与许可**　用例提取、比较和报告生成由本项目实现，源码采用 MIT 许可。命令行通过 Node.js 读写文件。
- **JSON Schema Test Suite**　采用两个历史版本的 draft7 测试数据（MIT）。两版各有 882 条记录，报告识别出 1 条新增、1 条删除，并列出 4 条编号重复提示。 [上游仓库](https://github.com/json-schema-org/JSON-Schema-Test-Suite)
- **JSON Patch Tests**　采用历史测试数据（Apache-2.0），复核同一个补丁从预期报错改为预期成功的用例。两份快照随附同版本的原始署名 `Copyright 2012 The Authors`、致谢和 Apache-2.0 全文。 [上游仓库](https://github.com/json-patch/json-patch-tests)

AI 参与了设计、编码、测试和文档整理。 [数据来源与许可](../THIRD_PARTY_NOTICES.md) · [样例报告](../examples/demo/report.md) · [测试记录](VALIDATION.md)
