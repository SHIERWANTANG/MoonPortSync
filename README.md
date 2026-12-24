# MoonPortSync

用 MoonBit 编写的本地结构化数据对比合并工具与上游测试用例变更追踪器。

当前版本 **v0.3.1** · [更新记录](CHANGELOG.md) · [工作台指南](docs/STUDIO.md) · [测试同步配置](docs/CONFIGURATION.md) · [架构与取舍](docs/ARCHITECTURE.md) · [验证记录](docs/VALIDATION.md)

MoonPortSync 解决两类具体问题：

1. **结构化数据与表格对账**：对比两版 JSON、CSV、TSV 或 JSONL，按唯一主键消除行序干扰，标记字段删除和类型变化，逐项选择保留旧值或采用新版，导出合并结果以及可校验的正向/回退 JSON Patch。
2. **移植库上游测试同步**：对比上游测试集的新旧版本（单文件或整个目录），定位“用例编号和输入没变、预期结果改了”这类本地全绿测试容易掩盖的变化，并核对维护者登记的本地断言位置与跳过理由。

同一套 MoonBit 核心提供三种入口：单文件离线工作台 `MoonPortSync.html`、Node.js 宿主命令行 `cmd/main`，以及可直接依赖的 MoonBit 库 `moonportsync/moonportsync`。

![MoonPortSync v0.3.1 离线工作台：左栏按风险分类，右栏显示上下文差异与保留/采用切换](docs/studio.png)

## 快速开始

### 1. 离线工作台（无需安装工具链）

从 [v0.3.1 Release](https://github.com/SHIERWANTANG/MoonPortSync/releases/tag/v0.3.1) 下载 `MoonPortSync.html`（或在仓库中下载原文件），本地双击用浏览器打开。页面内置四组可编辑示例（接口升级、配置漂移、CSV 库存对账、日期测试移植），全部计算在浏览器本地 Web Worker 内执行，不联网、不上传输入。

需要暂停或转交排查现场时，可在「导出结果 → 保存工作台副本」生成新的独立 HTML，重新打开即恢复两版输入、规则与逐项取舍（副本包含完整原文，外发前请检查敏感字段）。

### 2. 命令行运行

环境要求：MoonBit 工具链与 Node.js 22 及以上版本。在仓库根目录运行：

```sh
# 1) 对比两份 JSON，忽略动态字段 /requestId，导出正向 JSON Patch
moon run cmd/main -- --old examples/studio/orders-v1.json --new examples/studio/orders-v2.json --ignore /requestId --format patch --output forward.json

# 2) 在旧版副本上试跑补丁，生成合并后的 JSON
moon run cmd/main -- --old examples/studio/orders-v1.json --apply forward.json --output merged.json

# 3) 按主键 /sku 对账两份行序不同的 CSV，输出 Markdown 报告或合并 CSV
moon run cmd/main -- --old examples/studio/inventory-old.csv --new examples/studio/inventory-new.csv --key /sku --output inventory.md
moon run cmd/main -- --old examples/studio/inventory-old.csv --new examples/studio/inventory-new.csv --key /sku --format csv --output merged.csv

# 4) 测试同步：对比上游新旧测试集并核对本地测试清单
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

在 CI 或脚本中需要精确区分退出码时，建议先编译再直接用 Node 执行：

```sh
moon build --target js --release
node _build/js/release/build/cmd/main/main.js --old examples/studio/orders-v1.json --new examples/studio/orders-v2.json --ignore /requestId --format json --fail-on-risk
```

## 核心能力与实现机制

### 精确十进制数值与严格解析

常规 JavaScript 工具经由 `JSON.parse` 处理数字时，IEEE-754 双精度会吞掉超大整数差异（如 `9007199254740992` 与 `9007199254740993` 相等）并丢失小数原始写法。

MoonPortSync 在解析阶段开启 `reject_duplicate_keys=true` 与 `preserve_number_repr=true`：

- 对象比较忽略键顺序；数组默认按下标比较；数字保留原始字面量，提取有效数字并用 `BigInt` 调整指数后比较。因此 `1`、`1.0`、`1e0` 判定等值，而 `9007199254740992` 与 `9007199254740993`、`1e500` 与 `1e501` 严格区分。
- 浏览器工作台与 Worker 边界全程以字符串传递用户数据，界面展示、合并输出与补丁回放不经过 JS `Number` 转换。
- 遇到重复 JSON 对象键直接报错拒绝，避免后键静默覆盖前键。

### 主键对齐、部分合并与双向补丁

在 `--key /sku` 或工作台表格模式下，工具要求每条顶层记录的主键非空、唯一且为字符串或数字（区分 `"1"` 与 `1`），CSV / TSV 单元格统一按文本保留前导零。

为了让任意子集的选择性合并都能生成地址无误的正向和回退补丁，[data_diff.mbt](data_diff.mbt) 固定按三阶段生成操作：

1. 先遍历并修改所有配对行（操作旧下标）；
2. 按旧下标从大到小删除未被保留的移除行，避免删除前项导致后续下标偏移；
3. 按合并数组当前实际长度 `result.length()` 追加被采纳的新增行，跳过被拒绝的新增项时下标自动紧缩。

每采纳一项修改即同步记录反向操作，最终逆序输出为 `undo` 补丁。[patch_test.mbt](patch_test.mbt) 对包含 8 处变更（数组增删、行重排、类型变化、特殊键转义）的样例枚举了全部 256 种合并子集，逐一验证 `apply(old, patch) == merged` 且 `apply(merged, undo) == old`。

合并 CSV 导出（[csv_output.mbt](csv_output.mbt)）将单列主键放在首列，其余列保留原表首次出现顺序；对可能被电子表格当作公式执行的文本自动加单引号前缀，同时豁免 `-5`、`-12.50` 这类严格负十进制数以保证往返一致。

### 上游测试用例变更追踪

移植开源库跟进上游升级时，维护者通过 `config.json` 指定分组与用例的 JSON Pointer 选择器（支持单文件或递归目录），可用 `$file`、`$key`、`$group_key` 及多个字段组合成稳定 ID：

- 明确分类 `added`、`removed`、`input_changed`、`expected_changed`、`input_and_expected_changed`。
- 若一侧缺少 ID 或选择器分支缺失，另一侧的单边用例不会误报为确定增删，而是单独归入 `candidates`（`pairing_uncertain`）并给出诊断位置。
- 本地清单 `local.json` 支持 `pending`、`ported`、`skipped`、`removed` 四种状态，核对 `input`、`expected`、`reviewed_version` 及跳过用例的完整节点 `content`，标出过时断言（`stale_expectation`）和失效跳过理由（`skip_invalidated`）。
- 模板生成（`--init-local`）与工作台复核登记通过 [readable_id.mbt](readable_id.mbt) 将规范化数字 ID 还原为常规十进制写法，同时保持底层精确匹配。

### 单核心多目标与离线隔离

所有解析、对比、合并、补丁和报告渲染都在 MoonBit 中实现；`cmd/main/host.mbt` 仅保留极薄的 Node 文件 I/O 和路径防护层，`studio/` 仅负责界面状态与 DOM 渲染。

- 离线构建脚本 [scripts/build_studio.mbtx](scripts/build_studio.mbtx) 将编译后的 release 版 `studio.js` worker、前端资源、示例与开源许可打包为单文件 `MoonPortSync.html`。
- 页面 CSP 限制为 `default-src 'none'; script-src 'unsafe-inline'; worker-src blob:; img-src data:; style-src 'unsafe-inline'; connect-src 'none'; base-uri 'none'; form-action 'none'`。
- 页面复用单个常驻 Worker 顺序分发请求并缓存最近一次通用对比的解析结果与合并方案。本机对 10,000 条记录（约 1.17 MB）重复切换补丁预览的对照测试中，耗时从 v0.3.0 的 219–312 ms 降至 20–46 ms（详见[验证记录](docs/VALIDATION.md)）。

### 边界与不做事项

- **不执行用户代码**：测试同步仅比对上游快照与维护者声明，不代替运行本地测试套件。
- **不做模糊匹配**：不猜字段重命名，也不在重复 ID 或缺字段时按数组下标回退配对。
- **文件与格式边界**：工作台单侧输入上限 5 MiB，CLI 单文件 32 MiB、目录上限 4096 文件 / 128 MiB；不直接读取二进制 XLSX（可从 Excel 复制为 TSV 或另存 UTF-8 CSV）。
- **补丁范围**：支持 RFC 6902 的 `add`、`remove`、`replace`、`test`，暂不支持 `move`、`copy` 和删除根文档；生成的补丁针对对应基准快照，跨版本应用建议手动补充 `test` 校验。
- **写入防护**：CLI 禁止把输出写回配置文件、输入文件（含真实路径与 NTFS 硬链接别名）或任一快照目录内部，写入时采用临时文件加原子重命名。

## 命令行参考

| 参数 | 适用模式 | 说明 |
| --- | --- | --- |
| `--old <file> --new <file>` | 通用对比 | 指定旧版与新版文件（按扩展名识别 `.json`、`.jsonl`、`.ndjson`、`.csv`、`.tsv`，其余按 JSON） |
| `--key <pointer>` | 通用对比 | 按顶层记录唯一字段对齐，如 `--key /sku`；省略时按文档结构对比 |
| `--ignore <pointer>` | 通用对比 | 忽略指定路径前缀，`*` 匹配单段，可重复传入（含 `*` 时请加引号） |
| `--old <file> --apply <patch>` | 补丁试跑 | 在基线副本上按序执行 JSON Patch，输出格式化 JSON |
| `--config <file>` | 测试同步 | 读取测试同步配置文件，配置内相对路径以该文件所在目录为基准 |
| `--init-local` | 测试同步 | 从新版快照生成全部为 `pending` 状态的本地清单模板（存在提取诊断时拒绝生成） |
| `--format <fmt>` | 通用 / 测试 | 默认 `markdown`；通用对比支持 `markdown`、`json`（`data-1`）、`merged`、`csv`、`patch`、`undo`；测试同步支持 `markdown`、`json`（schema v2） |
| `--fail-on-risk` | 通用对比 | 存在未忽略的删除或类型变化时返回退出码 `1` |
| `--fail-on-review` | 通用 / 测试 | 通用对比有任意未忽略变更时返回 `1`；测试同步存在未确认变更、候选或诊断时返回 `1` |
| `--output <file>` | 全部 | 输出到指定路径（缺省写标准输出），自动检查防止覆盖输入 |
| `--help`, `-h`, `--version` | 全部 | 输出帮助或版本号 |

退出码约定：`0` 执行完成（开启门禁时表示无阻塞项）；`1` 触发 `--fail-on-risk` 或 `--fail-on-review` 门禁；`2` 参数、配置、解析、补丁执行或文件 I/O 错误。

## 作为 MoonBit 库使用

根包 `moonportsync/moonportsync` 不依赖文件系统或网络，可在 JS 和 Wasm 目标直接调用。

公开接口（以 [pkg.generated.mbti](pkg.generated.mbti) 为准）：

- 通用数据：`read_data`、`diff_data`、`apply_data_patch`、`DataReport::render`
- 测试同步：`parse_config`、`canonical_json`、`compare_texts`、`compare_files`、`local_template`、`readable_id`、`Report::needs_review`、`Report::to_markdown`、`Report::to_json_string`

```moonbit
// 通用数据对比、部分合并与补丁回放
let old = @moonportsync.read_data("sku,qty\nA,10\nB,20", "csv")
let new = @moonportsync.read_data("sku,qty\nB,25\nA,10\nC,5", "csv")
let report = @moonportsync.diff_data(old, new, key="/sku", keep=[1])
let merged = @moonportsync.apply_data_patch(old, Json::array(report.patch))
let csv_text = report.render("csv")

// 上游测试集比对与本地清单核对
let test_report = @moonportsync.compare_texts(old_json, new_json, local_json, config_json)
if test_report.needs_review() {
  println(test_report.to_markdown())
}
```

更多用法见 [data_test.mbt](data_test.mbt)、[patch_test.mbt](patch_test.mbt) 和 [sync_test.mbt](sync_test.mbt)。

## 真实数据集与自动化验证

仓库内置两组固定上游提交的公开测试集（附 SHA-256 / Git blob 校验和原版许可）：

- **JSON Schema Test Suite（draft7 完整目录）**：旧版 57 个文件、新版 56 个文件，各 882 条记录。工具识别出 `type.json` 中 1 条新增、`optional/zeroTerminatedFloats.json` 中 1 条删除、877 条未变，并显式报出 `anyOf.json` 中 4 条重复 ID 诊断。[查看报告](examples/json-schema-directory/report.md)
- **JSON Patch Tests（`f4962be` → `a27a73c`）**：两版各 51 条记录。以 `doc + patch` 组合内容 ID 定位第 6 条同一补丁预期从报错变为成功的变更，同时报出 18 条缺失显式字段的诊断。[查看报告](examples/json-patch/report.md)

本地运行完整验证流程：

```sh
moon fmt --check
moon fmt --check scripts/verify.mbtx scripts/refresh_reports.mbtx scripts/import_schema_directory.mbtx scripts/build_studio.mbtx
moon check --deny-warn
moon test --deny-warn                     # JS 目标：71/71 通过（含 cmd/studio 白盒测试）
moon test --target wasm --deny-warn       # Wasm 目标：69/69 通过
moon run --target wasm --deny-warn scripts/verify.mbtx       # CLI 端到端与 6 份金标准报告比对
moon run --target wasm --deny-warn scripts/build_studio.mbtx # 重建 MoonPortSync.html
python tests/studio_browser.py --channel msedge              # 离线浏览器交互回归（可选）
```

GitHub Actions（[.github/workflows/ci.yml](.github/workflows/ci.yml)）在 Ubuntu 上每次提交均校验全部第三方许可哈希、双目标单测、CLI 端到端以及重建前后的两轮离线 Chromium Playwright 回归。

## 仓库结构

```text
.
├── json_value.mbt          # 严格 JSON 解析、BigInt 十进制规范化、JSON Pointer 与选择器
├── tabular.mbt             # CSV / TSV / JSONL 解析
├── csv_output.mbt          # 保序 CSV 导出与公式前缀防护
├── data_diff.mbt           # 结构递归、主键对齐、部分合并与双向补丁生成
├── data_report.mbt         # 通用对比 Markdown / JSON / CSV / 补丁渲染
├── patch.mbt               # 独立副本 JSON Patch 执行器
├── config.mbt / extract.mbt / compare.mbt / report.mbt / template.mbt / readable_id.mbt
├── cli/                    # CLI 参数解析与校验
├── cmd/main/               # Node.js 宿主 CLI 与文件防护层
├── cmd/studio/             # 浏览器 Worker 协议层、缓存与复核写回
├── studio/                 # 工作台 HTML / CSS / JS 源码
├── scripts/                # .mbtx 构建、验收与数据导入脚本
├── tests/studio_browser.py # Playwright 离线浏览器端到端回归
├── examples/               # 日期演示、排版对照、工作台样例及 JSON Schema / JSON Patch 固定快照
├── docs/                   # 工作台指南、配置参考、架构取舍、验证记录
└── MoonPortSync.html       # 构建产出的独立离线工作台
```

## 许可与数据来源

项目源码采用 [MIT 许可](LICENSE)。第三方测试快照与内置 `moonbitlang/core` 声明及校验值见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
