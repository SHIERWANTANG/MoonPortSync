# 第三方数据与许可

## JSON Patch Tests

`examples/json-patch/old.json` 和 `new.json` 均取自 json-patch-tests 的 `tests.json`。两个历史提交的 README 内容完全相同，版权声明均为 **Copyright 2012 The Authors**，许可为 Apache License, Version 2.0。README 的 Credits 段保留了 Byron Ruth 和 Mike McCabe 的贡献记录。

| 随包文件 | 上游数据 | 同一提交的原始声明 |
| --- | --- | --- |
| [old.json](examples/json-patch/old.json) | [f4962be / tests.json](https://github.com/json-patch/json-patch-tests/blob/f4962be7813732a1fc06e01d17c316ac79226733/tests.json) | [f4962be / README.md](https://github.com/json-patch/json-patch-tests/blob/f4962be7813732a1fc06e01d17c316ac79226733/README.md) |
| [new.json](examples/json-patch/new.json) | [a27a73c / tests.json](https://github.com/json-patch/json-patch-tests/blob/a27a73cc6269f1d9277459bf1b8d2e0595945f86/tests.json) | [a27a73c / README.md](https://github.com/json-patch/json-patch-tests/blob/a27a73cc6269f1d9277459bf1b8d2e0595945f86/README.md) |

源码包收录[两份快照共用的完整历史 README](examples/json-patch/HISTORICAL_README.md) 和 [Apache-2.0 许可全文](examples/json-patch/LICENSE)。历史 README 的 Git blob 为 `2ec7aa14cfaef3bcddfaed949a8a16a899876424`。[另一份 README](examples/json-patch/UPSTREAM_README.md) 来自后续提交 `f008f49`，保留该版本的 2014 年声明作为补充。每份快照及声明的完整提交号和 SHA-256 见[来源清单](examples/provenance.json)。

## JSON Schema Test Suite

`examples/json-schema/{old,new}.json` 是上游两个提交的 `tests/draft7/type.json`。`examples/json-schema-directory/{old,new}` 分别包含相同提交下完整的 `tests/draft7` 目录，共 57 和 56 个 JSON 文件。两个提交均声明 `Copyright (c) 2012 Julian Berman`，随包的 [MIT 许可全文](examples/json-schema/LICENSE) 与两份原件一致。[旧版许可](https://github.com/json-schema-org/JSON-Schema-Test-Suite/blob/240fbf6db667a1a3716aa6c0235b14a298d8c454/LICENSE) · [新版许可](https://github.com/json-schema-org/JSON-Schema-Test-Suite/blob/71f55b36be0d404804023b433f745e46af07b1ae/LICENSE) · [逐文件来源及 Git blob](examples/json-schema-directory/provenance.json)

## 申报书字体

申报书 PDF 嵌入 Noto Sans SC 字体子集。字体中的版权记录为 `© 2014-2021 Adobe (http://www.adobe.com/), with Reserved Font Name 'Source'.`。字体版权记录与 SIL Open Font License 1.1 全文同时保存在 [NotoSansSC-OFL.txt](docs/licenses/NotoSansSC-OFL.txt) 和 PDF 的同名附件中。[字体项目许可原文](https://github.com/notofonts/noto-cjk/blob/f8d157532fbfaeda587e826d4cd5b21a49186f7c/Sans/LICENSE)

## MoonPortSync 自有内容与运行环境

MoonPortSync 源码采用 [MIT 许可](LICENSE)。订单、配置、库存、日期、排版演示和 `local.json` 本地映射由本项目编写。第三方测试数据保留上游许可及原始内容。命令行使用 MoonBit 工具链和 Node.js。

离线工作台内含编译后的 MoonBit 核心库代码。`moonbitlang/core` 的 Apache-2.0 许可和 Copyright 2025 International Digital Economy Academy 声明见 [MoonBit-core.txt](docs/licenses/MoonBit-core.txt)。在工作台左下角的「MoonBit 驱动」中可查看项目及核心库许可。
