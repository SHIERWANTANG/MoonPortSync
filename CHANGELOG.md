# Changelog

## 0.2.0 — 2026-11-30

- 新增目录快照、`compare_files`、`$file/$key/$group_key` 字段引用，继续支持标准 JSON Pointer 元组索引。
- 隔离缺失选择器分支；候选新增/删除保留在 `candidates`，不会被静默吞掉或升级为确定结论。
- 引入 pending/ported/skipped/removed 生命周期，核对输入、预期、版本和跳过内容；已确认变化保留证据且不阻塞复核门禁。
- 增加 `--init-local` 待确认模板；Markdown 风险排序、字段级摘要、长值折叠。
- 输出禁止写入快照目录；保留真实路径/硬链接保护与临时文件替换。
- 接入完整历史 JSON Schema draft7 目录，加入公开套件演示映射；45 项测试与六份报告端到端验证。
- JSON 输出升级为 schema_version 2；详见配置参考中的迁移说明。

## 0.1.0 — 2026-11-29

- 实现 MoonBit 核心库和 Node 宿主 CLI。
- 配置式分组/平铺提取、组合 ID、精确 JSON 规范化。
- 新增、删除、输入及预期变化追踪；本地映射与跳过记录复核。
- 重复 ID、缺字段、歧义和孤立映射诊断。
- Markdown/JSON 报告、CI 退出码、输入覆盖保护。
- 提供日期演示、排版对照、JSON Schema 与 JSON Patch 固定历史数据。
- 增加双目标测试、端到端 `.mbtx` 验收、来源许可与参赛材料。
