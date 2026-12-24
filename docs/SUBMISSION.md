# MoonPortSync 项目申报书

2026 年 12 月 MoonBit 黑客松 · v0.3.1

## 基本信息

- **项目名称**　MoonPortSync（本地结构化数据对比合并与上游测试变更追踪工具）
- **参赛者**　SHIERWANTANG（GitHub ID）
- **联系方式**　由参赛者在报名表中填写
- **GitHub 仓库链接**　https://github.com/SHIERWANTANG/MoonPortSync
- **项目方向**　开发者工具与数据处理（原创项目）

## 解决的具体问题

在 MoonBit 生态移植开源库（例如 JSON Schema、JSON Patch）并跟进上游升级时，经常遇到一种隐蔽问题：某条测试用例的编号和输入都没变，但上游改了预期结果。本地测试按旧规则跑仍然全绿，人工去翻几百条 JSON 极容易漏掉。

进一步把这套精确对比核心用到日常排障时，另一个痛点也很常见：接口返回值的数值变成字符串（`299.00` 变成 `"299.00"`）、导出的 CSV/JSONL 行序被打乱，或者需要只采纳其中几处变更并能随时回退。常规按行 diff 在重排时噪点极大，基于 JS `Number` 的工具会丢掉大整数精度（`9007199254740993` 被舍入），也很难直接给出可验证的双向补丁。

## 实现路径与范围演进

项目以一套不依赖 I/O 的 MoonBit 核心库（`moonportsync/moonportsync`）为底座，同时编译到 JS 和 Wasm：

1. **原申报目标完整交付（测试同步，v0.1.0–v0.2.3）**：支持单文件与递归目录用例提取、组合 ID（含 `$file`/`$key`/`$group_key`）、精确十进制规范化（`preserve_number_repr` + `BigInt` 指数）、重复键/缺字段隔离（单边不确定记录归入 `candidates`）、本地清单 `pending`/`ported`/`skipped`/`removed` 复核周期、`--init-local` 模板生成及 `--fail-on-review` CI 门禁。
2. **赛期内实质扩展（通用对比、补丁引擎与离线工作台，v0.3.0–v0.3.1）**：
   - 复用精确 JSON 与 JSON Pointer 引擎，新增 CSV/TSV/JSONL 解析、按唯一主键跨行序对齐、路径前缀与 `*` 忽略、删除与类型变化风险筛选，以及保留原列序、豁免严格负十进制且防护公式注入的 CSV 导出。
   - 实现三阶段选择性合并与双向补丁生成（先改配对行 → 旧下标降序删 → 按实时长度追加，同步逆序输出 `undo`），并在独立副本上支持 `add`/`remove`/`replace`/`test` 补丁试跑。
   - 将 MoonBit 编译为常驻 Web Worker 打包进单文件 `MoonPortSync.html`（CSP 限制 `default-src 'none'; connect-src 'none'`），缓存最近一次解析和合并方案，支持保存可续编工作台副本与浏览器内复核登记。

**明确边界（不做的内容）**：不解析或执行被测源码，不代替运行测试；不做模糊名称匹配或自动猜测重命名；不建在线后端，不直接解析二进制 XLSX；补丁暂不支持 `move`/`copy` 与删除根文档；全内存比较（工作台单侧上限 5 MiB，CLI 单文件 32 MiB、目录上限 4096 文件 / 128 MiB）。

## 验证结果与交付物

- **单元测试**：JS 目标 71/71 通过（含 `cmd/studio` 白盒测试），Wasm 目标 69/69 通过，零警告；`patch_test.mbt` 对 8 处变更的重排记录枚举全部 256 种合并子集，验证正向与回退补丁精确往返。
- **真实数据对照**：JSON Schema Test Suite draft7 完整目录（旧 57 / 新 56 文件，各 882 条记录）检出 1 条新增、1 条删除及 4 条重复 ID 诊断；JSON Patch Tests 历史提交（各 51 条记录）检出第 6 条同输入预期反转及 18 条缺字段诊断。
- **端到端与浏览器回归**：`scripts/verify.mbtx` 校验 6 份金标准报告、退出码 0/1/2 与输入防覆盖保护；`tests/studio_browser.py` 在断网浏览器中验证全部交互、Worker 复用、超时恢复与副本重开；10,000 条记录（1.17 MB）重复补丁预览经 Worker 缓存优化从 219–312 ms 降至 20–46 ms。
- **持续集成**：GitHub Actions 在 Ubuntu 上逐次校验第三方许可 SHA-256、`moon fmt/check`、双目标单测、CLI 端到端以及重建前后的两轮离线 Chromium 回归。

## 原创性与许可说明

项目核心逻辑、命令行与工作台均为原创 MoonBit 实现，源码采用 MIT 许可；命令行经由 Node.js 读写文件；离线包内嵌的 `moonbitlang/core` 附 Apache-2.0 声明。用于验证的 JSON Schema Test Suite（MIT）与 JSON Patch Tests（Apache-2.0，保留历史提交原文 README 及 `Copyright 2012 The Authors` 署名）均完整记录来源与校验值。AI 参与了编码、测试与文档整理，项目边界、技术取舍与回归验证由参赛者负责。
