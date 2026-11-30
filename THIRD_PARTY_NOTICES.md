# 第三方数据与许可

MoonPortSync 源码采用 MIT。示例中的第三方数据保留各自许可，不因放入本仓库而重新授权。

| 内容 | 来源与固定版本 | 许可 |
| --- | --- | --- |
| `examples/json-schema/old.json` | JSON-Schema-Test-Suite，`240fbf6db667a1a3716aa6c0235b14a298d8c454`，`tests/draft7/type.json` | MIT，Copyright (c) 2012 Julian Berman |
| `examples/json-schema/new.json` | 同上，`71f55b36be0d404804023b433f745e46af07b1ae` | 同目录 LICENSE |
| `examples/json-patch/old.json` | json-patch-tests，`f4962be7813732a1fc06e01d17c316ac79226733`，`tests.json` | Apache-2.0，Copyright 2014 The Authors（上游现有许可声明） |
| `examples/json-patch/new.json` | 同上，`a27a73cc6269f1d9277459bf1b8d2e0595945f86` | 同目录 LICENSE 与 UPSTREAM_README.md |

四份 JSON 均为原始 Git blob，没有筛选、补字段或人为改动预期。JSON Patch 的许可声明取自 `f008f492dec8ba5c17f6ef938d6dca456c54bb22` 的 README，并保留其原有来源说明。历史快照早于这份声明；分发依据为上游仓库目前公开声明的 Apache-2.0 许可。

原始项目：[JSON Schema Test Suite](https://github.com/json-schema-org/JSON-Schema-Test-Suite)、[JSON Patch Tests](https://github.com/json-patch/json-patch-tests)。每个文件的来源、完整提交和 SHA-256 见 [provenance.json](examples/provenance.json)。

v0.2.0 新增 `examples/json-schema-directory/{old,new}`，分别为同一 JSON Schema 固定提交下完整 `tests/draft7` 目录的 57/56 个原始 JSON Git blob。MIT 许可见 [JSON Schema LICENSE](examples/json-schema/LICENSE)，每个文件的原始路径、提交、Git blob SHA-1 见 [目录来源记录](examples/json-schema-directory/provenance.json)。导入脚本逐个校验 blob hash；文件未筛选、未修复重复记录、未改动预期。`local.json` 为本项目自编演示映射，不属于上游数据，也不代表真实移植项目状态。

演示与排版对照数据为本项目自编，用于展示工具行为，不冒充真实上游缺陷。运行库仅使用随 MoonBit 工具链提供的 `moonbitlang/core`，其许可为 Apache-2.0；Node.js 提供文件与进程宿主接口。
