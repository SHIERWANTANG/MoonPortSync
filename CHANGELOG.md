# Changelog

## 0.2.3 — 2026-12-05

- 两份 JSON Patch 测试快照随附所选提交的完整 README，保留 2012 年的版权声明及致谢。来源清单分别对应到两个历史提交。
- 申报书 PDF 随附嵌入字体的版权与许可。

## 0.2.2 — 2026-12-03

- 首页现在用一条命令生成示例报告，并解释怎样从报告里的旧、新预期找到要改的本地测试。
- 首次接入指南给出可以直接复制的三份文件，再演示怎样关联本地测试。参赛的一页说明与首页使用同一条命令。

## 0.2.1 — 2026-12-01

- 首次接入时，提供新版 JSON 即可用 `--init-local` 生成待核对清单。配置里指定的本地记录一旦创建，再次初始化会阻止覆盖。
- Markdown 预览按 Unicode 码点计数。超过 240 个码点才截断并提供完整输入与预期，乐符等字符在边界处也能完整显示。
- 首页给出可直接复制的输入和命令。参赛材料附一页 PDF 和日期示例，源码下载、模块版本和命令行版本统一为 `0.2.1`。

## 0.2.0 — 2026-11-30

- 新增目录快照、`compare_files`、`$file/$key/$group_key` 字段引用，继续支持标准 JSON Pointer 元组索引。
- 隔离缺失选择器分支；候选新增/删除保留在 `candidates`，不会被静默吞掉或升级为确定结论。
- 引入 pending/ported/skipped/removed 生命周期，核对输入、预期、版本和跳过内容；已确认变化保留证据且不阻塞复核门禁。
- 增加 `--init-local` 待确认模板；Markdown 风险排序、字段级摘要、长值折叠。
- 输出禁止写入快照目录；保留真实路径/硬链接保护与临时文件替换。
- 接入完整历史 JSON Schema draft7 目录，加入公开套件演示映射；45 项测试与六份报告端到端验证。
- JSON 输出升级为 schema_version 2；详见配置参考中的迁移说明。

当时的[项目设计](https://github.com/SHIERWANTANG/MoonPortSync/blob/v0.2.0/docs/PROJECT_BRIEF.md)、[实施计划](https://github.com/SHIERWANTANG/MoonPortSync/blob/v0.2.0/docs/IMPLEMENTATION_PLAN.md)和[互评记录](https://github.com/SHIERWANTANG/MoonPortSync/blob/v0.2.0/docs/REVIEW_RESPONSE.md)可在该标签中查看。

## 0.1.0 — 2026-11-29

- 实现 MoonBit 核心库和 Node 宿主 CLI。
- 配置式分组/平铺提取、组合 ID、精确 JSON 规范化。
- 新增、删除、输入及预期变化追踪；本地映射与跳过记录复核。
- 重复 ID、缺字段、歧义和孤立映射诊断。
- Markdown/JSON 报告、CI 退出码、输入覆盖保护。
- 提供日期演示、排版对照、JSON Schema 与 JSON Patch 固定历史数据。
- 增加双目标测试、端到端 `.mbtx` 验收、来源许可与参赛材料。
