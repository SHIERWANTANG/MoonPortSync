# MoonPortSync 项目申报书

**1．项目名称**  
MoonPortSync（基于 MoonBit 的结构化数据对比合并与上游测试变更追踪工具）。

**2．项目简介**  
开源库移植到 MoonBit 并跟进上游升级时，原来要求通过的测试可能改为要求报错，而本地测试仍按旧规则运行照样全绿。MoonPortSync 读取原库新旧两版的 JSON 测试数据，逐条列出用例的新增、删除以及输入或预期结果的变化，并可关联维护者登记的本地测试位置与跳过理由。复用同一套精确对比核心，工具也支持本地对比和选择性合并两版 JSON、CSV、TSV 或 JSONL，定位字段删除、类型变化及行序重排后的实际改动，导出合并结果与可回退的 JSON Patch。项目提供单文件离线工作台、命令行工具与可复用的 MoonBit 比较库。

**3．项目方向与通用性**  
项目属于 MoonBit 开发者工具与数据处理方向。核心解析、比较与补丁逻辑全部用 MoonBit 实现，不依赖文件系统或网络，可同时编译到 JS（Node 命令行与浏览器常驻 Web Worker）和 Wasm 目标。测试同步模式通过配置指定用例编号、输入和预期字段，已复用在 JSON Schema 和 JSON Patch 两套结构不同的公开测试集上；通用对比模式无需配置，可直接处理接口返回值、配置文件或带唯一主键的数据表。

**4．预期使用场景**

- **跟进原库升级并核对本地测试。** 维护者比较两版上游测试目录。以 JSON Schema draft7 为例，两版各有 882 条记录，报告找出 1 条新增、1 条删除并列出 4 条重复 ID 位置；在日期示例中，新版改将 `2026-2-9` 从接受变为拒绝，报告直接指向本地清单登记的断言位置，并提醒重核失效的跳过理由。
- **排查接口与配置漂移并选择性合并。** 联调或发布前对比两版 JSON，忽略 `/requestId` 等动态路径，定位数字变字符串（如 `299.00` 变为 `"299.00"`）和字段删除等风险；在离线工作台逐项选择保留旧值或采用新版，导出合并结果并在内存副本上试跑正向与回退补丁。
- **重排表格对账与合并前自动检查。** 按唯一主键（如 `/sku`）对齐行序不同的 CSV、TSV 或 JSONL，导出保留原列序与普通负数的合并 CSV；在 CI 中启用 `--fail-on-risk` 或 `--fail-on-review`，存在未忽略风险、待复核变化或诊断时以非零退出。

**5．拟实现的核心功能**  
核心包含两条共用精确十进制规范化（`preserve_number_repr` + `BigInt` 指数，拒绝重复 JSON 键）与 JSON Pointer 引擎的处理路径：一是测试同步，支持单文件与递归目录提取、多字段及 `$file`/`$key`/`$group_key` 组合 ID、缺失分支隔离（不确定项保留在 `candidates`）、`pending`/`ported`/`skipped`/`removed` 本地清单审计、`--init-local` 模板与易读数字 ID；二是通用数据与表格对比，支持按主键对齐、路径前缀与 `*` 忽略、三阶段部分合并与逆序 `undo` 补丁、独立副本 `add`/`remove`/`replace`/`test` 补丁试跑、保序防公式注入 CSV 导出，以及零联网单文件离线工作台 `MoonPortSync.html`。明确不做被测源码解析执行、模糊重命名猜测、在线后端托管及直接读写 XLSX。以上功能已在 v0.3.1 实现，JS 目标通过 71 项测试（含工作台 Worker 白盒测试）、Wasm 目标通过 69 项测试，含 256 种重排合并子集正向与回退全枚举验证、6 份可复现示例报告、CLI 端到端验收及 GitHub Actions 双轮 Playwright 离线浏览器回归。

**6．项目性质**  
原创开发者工具。解析、精确数字比较、差异合并、补丁执行、报告渲染与工作台后端均由 MoonBit 实现，命令行通过薄层 Node.js 读写文件并做防覆盖校验，离线工作台前端由静态 HTML/CSS/JS 组成。AI 参与了设计、编码、测试和文档整理，项目边界、技术取舍与回归验证由参赛者负责。

**7．移植来源与许可证**  
本工具没有移植上游，源码采用 MIT 许可证；离线工作台内置编译后的 `moonbitlang/core`，随附 Apache-2.0 声明。用于验证的 JSON Schema Test Suite 数据采用 MIT 许可，JSON Patch Tests 数据采用 Apache-2.0 许可，仓库完整保留两份 JSON Patch 快照共用的历史 README（载明 `Copyright 2012 The Authors` 与原作者致谢）及来源校验值。[第三方数据与许可](https://github.com/SHIERWANTANG/MoonPortSync/blob/v0.3.1/THIRD_PARTY_NOTICES.md)

**8．GitHub 仓库与开发记录**  
项目由 SHIERWANTANG 公开发布（联系方式见报名表）。提交历史完整记录了从 v0.1.0 核心测试同步、v0.2.x 目录支持与本地清单核对，到 v0.3.1 通用数据对比、补丁引擎、离线工作台与浏览器回归的迭代过程。[项目仓库](https://github.com/SHIERWANTANG/MoonPortSync) · [提交历史](https://github.com/SHIERWANTANG/MoonPortSync/commits/main/) · [v0.3.1 发布页](https://github.com/SHIERWANTANG/MoonPortSync/releases/tag/v0.3.1)
