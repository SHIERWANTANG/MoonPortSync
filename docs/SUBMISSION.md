# MoonPortSync 项目申报书

2026 年 12 月 MoonBit 黑客松 · 当前版本 **v0.3.1** · [下载一页 PDF](MoonPortSync-brief.pdf)

## 基本信息

- **项目名称**　MoonPortSync（离线数据对比与测试同步工作台）
- **参赛者**　SHIERWANTANG（GitHub ID）
- **联系方式**　由参赛者在报名表中填写
- **GitHub 仓库链接**　[https://github.com/SHIERWANTANG/MoonPortSync](https://github.com/SHIERWANTANG/MoonPortSync)
- **项目方向**　MoonBit 开发者工具 / 数据比对与测试维护
- **是否为移植项目**　否。MoonPortSync 是原创开发者工具。

## 项目简介

MoonPortSync 是基于 MoonBit 构建的离线数据对比与测试同步工具，提供**单文件离线工作台（`MoonPortSync.html`）**、**命令行工具**与 **MoonBit 核心库**三种形态。面对接口返回值升级、环境配置漂移、重排导出的业务表格，以及开源库移植到 MoonBit 后的上游测试预期变化，MoonPortSync 能精确定位删除、类型变化和逻辑差异，支持逐项保留旧值或采用新版、生成并试跑正反 JSON Patch，以及关联本地测试清单进行复核。所有计算均在本地完成，无需后端或联网。

## 核心功能范围

- **离线单文件工作台**　双击 `MoonPortSync.html` 即可离线运行，由编译到 JavaScript 的 MoonBit 常驻 Web Worker 驱动，内置四组可编辑示例（接口升级、配置漂移、库存对账、日期测试移植），支持粘贴/拖入文件、逐项取舍并保存可续编的工作台副本。
- **通用数据与表格对账**　支持 JSON、CSV、TSV、JSONL / NDJSON。可按唯一主键跨行序配对，按 JSON Pointer 前缀与 `*` 忽略路径，标记删除与类型变化风险；合并 CSV 保留原列序、支持普通负数原样往返并对公式文本加安全前缀。
- **选择性合并与双向补丁**　按逐项取舍生成合并结果、正向 JSON Patch 与逆序回退补丁；内置内存副本补丁试跑器，支持 `add`、`remove`、`replace`、`test` 并在失败时精确标出步骤。
- **精确数值与上游测试同步**　保留 JSON 原始十进制字面量并用 `BigInt` 比较指数，区分相邻大整数与同值不同写法；支持单文件及递归目录用例提取、重复/缺失诊断隔离、本地清单 `pending`/`ported`/`skipped`/`removed` 复核周期及易读数字 ID 展示。
- **命令行与自动化门禁**　提供 `--old`/`--new`/`--key`/`--ignore`/`--apply`/`--fail-on-risk` 与原 `--config`/`--init-local`/`--fail-on-review`，支持 Markdown、JSON、合并结果、CSV 与补丁导出，并保护输入文件与快照目录不被覆盖。
- **验证与可复现交付**　通过 JS（71/71）与 Wasm（69/69）双目标测试、256 种重排合并子集全枚举补丁回退验证、6 份可复现示例报告、CLI 端到端脚本及 GitHub Actions 双轮 Playwright 离线浏览器回归。

## 移植或参考说明

- **实现与许可**　核心解析、精确数字比较、差异合并、补丁执行与工作台逻辑由本项目用 MoonBit 实现，源码采用 MIT 许可；命令行通过 Node.js 读写文件；离线工作台随附 `moonbitlang/core`（Apache-2.0）声明。
- **JSON Schema Test Suite**　采用两个历史版本的 draft7 测试数据（MIT）。两版各有 882 条记录，报告识别出 1 条新增、1 条删除，并列出 4 条编号重复提示。 [上游仓库](https://github.com/json-schema-org/JSON-Schema-Test-Suite)
- **JSON Patch Tests**　采用历史测试数据（Apache-2.0），复核同一个补丁从预期报错改为预期成功的用例。两份快照随附同版本的原始署名 `Copyright 2012 The Authors`、致谢和 Apache-2.0 全文。 [上游仓库](https://github.com/json-patch/json-patch-tests)

AI 参与了设计、编码、测试和文档整理。 [使用指南](STUDIO.md) · [数据来源与许可](../THIRD_PARTY_NOTICES.md) · [样例报告](../examples/demo/report.md) · [验证记录](VALIDATION.md)
