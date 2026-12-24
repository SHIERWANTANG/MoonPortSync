# 验证记录

## v0.3.1 — 2026-12-24

2026-12-24 在 Windows 上重新检查。`moon fmt --check`、`moon check --deny-warn` 和 `scripts/verify.mbtx` 全部通过，六份原测试报告保持一致。JavaScript 目标 71/71 通过，Wasm 目标 69/69 通过。两项差额来自只编译到 JS 的 `cmd/studio` 浏览器接口测试。

| 复现项 | 修复后的检查结果 |
| --- | --- |
| CSV 列序、负数往返、公式文本 | 库存示例按 `sku,商品,库存,单价,仓库` 导出。`-5` 与 `-12.50` 往返不变，`-12+5` 等仍加保护前缀 |
| 记录定位 | 故障表头和第 1 条数据分别标出。空行、字段内换行不增加逻辑记录号 |
| 新增行排序 | 人工构造先新增整行再为另一行加字段的样本，核对两者按新版顺序显示 |
| 整行与根节点复制 | 模拟剪贴板分别收到 `MS-03`、`HB-06` 与 `#`，未接触系统剪贴板 |
| 输入、复核和进度 | 单侧 JSON 不完整时另一侧仍提供列名，正式比较拒绝错误输入。复核预填跳过理由。ID 100 在显示、模板和重登记后均可读。模拟离开事件验证未保存状态 |
| 离线计算 | 多次预览、导出和换项目共用一个 Worker。模拟一次丢失响应并缩短超时等待，重试后新 Worker 正常计算。另模拟浏览器阻止创建 Worker，确认显示启动说明 |

已在断网的无头 Edge 中运行 [浏览器回归用例](../tests/studio_browser.py)。远端 GitHub Actions（Ubuntu）已在 [main 流水线](https://github.com/SHIERWANTANG/MoonPortSync/actions/runs/51598148896) 与 [v0.3.1 标签流水线](https://github.com/SHIERWANTANG/MoonPortSync/actions/runs/51598149820) 中全项通过，覆盖第三方许可 SHA-256、`moon fmt/check`、JS/Wasm 测试、CLI 端到端以及重建前后的两轮离线 Chromium 浏览器回归。

### 本机补丁预览对照

使用同一台电脑和同一个断网的无头 Edge 进程，分别在新页面打开 v0.3.0 和 v0.3.1。每份 JSON 有 10,000 条记录，紧凑编码为 1,168,901 字节。两版只有 `/items/9001/qty` 从 5 变为 7。首次比较完成后，从详情进入补丁预览，读取并检查操作，再返回详情，共测四次。

| 本地版本 | 四次耗时（毫秒） | 页面累计创建 Worker 数 | 每次预览发给 Worker 的字符数 |
| --- | --- | --- | --- |
| v0.3.0 | 312、219、223、219 | 6 | 2,578,368 |
| v0.3.1 | 26、20、46、20 | 1 | 28 |

耗时包含 Playwright 点击和读取预览，未包含初次比较。此处只测试一个改动和重复预览，不代表更改合并选择、大量差异或其他设备上的性能。

## v0.3.0 本地试用版

2026-12-24 在中文路径的 Windows 环境中使用 Node.js 24.19.0、moon 0.1.20261126 和 moonc v1.0.0-rc1+3c0520448 验证。以下是本地结果。

| 检查 | 结果 |
| --- | --- |
| `moon check --deny-warn` | 通过 |
| `moon test --deny-warn` 和 `moon test --target wasm --deny-warn` | JS、Wasm 各 63 项通过，包含旧版 46 项 |
| `moon run --target wasm --deny-warn scripts/verify.mbtx` | 通过。六份旧版报告逐字一致，新增数据比较、CSV、退出策略、补丁生成、应用、回退和输入保护检查 |
| `moon run --target wasm --deny-warn scripts/build_studio.mbtx` | 生成独立 HTML，无需开发服务器 |
| Edge 无头浏览器断网验收 | 工作台载入、文件选择、粘贴和主键选择、筛选、选择性合并、各类结果下载、正反补丁试跑、错误步骤提示、保存及重开副本、状态登记与撤销均通过 |

[补丁回归测试](../patch_test.mbt)对有 8 处变化的同一组重排记录枚举了 256 种合并选择。每组都从旧数据执行正向补丁，验证与合并输出等值，再应用回退补丁核对与旧数据等值。该样本包括数组、增删行、类型变化和路径转义。其他测试还覆盖空值、长数字、重复主键、带引号和跨行的 CSV 单元格。

UI 验收包含 1440×900、1280×720 和 390、360 像素宽的模拟视口，观察到的网络请求中没有 HTTP 或 HTTPS 请求。导入含 HTML 标签和超大整数的样例后，副本重开保留精确值和纯文本。没有做真机移动端、所有浏览器或大数据性能认证。

## 历史记录

下文为 2026-12-03 的测试同步基线。按提交版本查看 Linux 上的运行结果，可打开 [GitHub Actions 记录](https://github.com/SHIERWANTANG/MoonPortSync/actions)。

## 自动化验证

| 检查 | 结果 |
| --- | --- |
| `moon check --deny-warn` | 通过，零警告 |
| `moon test --deny-warn` | JS 目标 46/46 |
| `moon test --target wasm --deny-warn` | Wasm 目标 46/46 |
| `scripts/verify.mbtx` | 真实 CLI 端到端通过 |

46 项中有 39 项核心/文档测试、3 项参数测试、4 项玩具移植测试。覆盖差异类型、精确数字、重复键与 ID、缺字段、JSON null、对象键/组键/文件身份与元组、分支隔离、跨文件身份冲突、pending/ported/skipped/removed 生命周期、跳过元数据确认、本地审计、模板安全、长值 Unicode 字符截断及 Markdown 转义。

端到端脚本启动编译后的 Node 程序，检查退出码 0/1/2、JSON 输出，并逐字比对 6 份已保存的 Markdown 报告。首次接入时只准备新版快照即可生成待核对清单。再次写入同一份本地记录会被拒绝。脚本也覆盖 UTF-8、相对路径、报告重复写入、快照目录保护，以及确认前后的退出码。

Windows 上另行建立输入文件的 NTFS 硬链接，尝试将报告写到该别名；CLI 拒绝写入，输入前后 SHA-256 一致。该检查为本地手动命令验证，不冒充已在 Linux CI 运行。

## 独立对照真实提交

### JSON Schema

[真实提交 71f55b36](https://github.com/json-schema-org/JSON-Schema-Test-Suite/commit/71f55b36be0d404804023b433f745e46af07b1ae) 在 draft7 的 `type.json` 中加入 `a float with zero fractional part is an integer`。旧 78、新 79 个用例；工具报告恰好 1 条新增、78 个未变、0 诊断。证据为新文件 `/0/tests/1`。与该文件 Git diff 一致。

### JSON Patch

[真实提交 a27a73cc](https://github.com/json-patch/json-patch-tests/commit/a27a73cc6269f1d9277459bf1b8d2e0595945f86) 修改 `tests.json` 第 6 条记录：`doc={"foo":null}`，相同 `add /foo = 1` 操作，预期从错误改为 `{"foo":1}`。工具以 `doc + patch` 组合身份配对，命中恰好 1 条 `expected_changed`，位置为两版 `/5`。该提交还改了描述文字，内容型身份仍能配对。

两版各 51 条原始记录，41 个行为未变、1 个预期改变、9 条无法完整提取。每版 7 条缺少显式 `expected/error`、2 条没有 `doc`；因此报告共 18 条诊断。工具不擅自推断“没有 expected 就应当返回原文档”。这里报告的是元数据不足，不判定上游测试错误。

首版选择早期历史提交用于复现实质预期变化；并非声称现代 JSON Patch 仍有此问题。该套件更新版本包含刻意构造的重复 `op` 对象键，本工具会拒绝此类文件；这种原始多键文本不能无损表示为普通 JSON Map，须由上游以字符串等形式导出后再比较。

## 命中与误报边界

### 完整 JSON Schema draft7 目录

采用相同固定提交，读取全部 `tests/draft7`：旧版 57 个文件、新版 56 个，包含 optional/format 子目录；两边各 882 条原始记录。识别 optional/zeroTerminatedFloats.json 中 1 条删除和 type.json 中 1 条新增、877 个未变化身份。anyOf.json 中有两组重复身份，每版各 2 条诊断，合计 4 条；不按数组位置编造新 ID 来掩盖歧义。源数据由导入脚本逐个比较 Git blob hash，来源列表随示例交付。

真实数据上的 local.json 是明确标注的演示记录：schema 新增保持 pending，目录中删除由维护者声明已处理，patch 原跳过理由失效。它们展示维护流程，不是声称已实现真实 JSON Schema/JSON Patch 移植库。自编 structured 示例另外验证对象组名、元组和嵌套目录，3 → 4 条记录、2 条变化、0 诊断。

自编日期示例预先约定 6 条变更：新增 1、删除 1、输入改变 1、只改预期 2、输入与预期同时改变 1；工具全部命中，排版项未误报。独立排版对照为 0 变更、0 诊断。

## 可选：重新导入完整目录数据

正常演示和测试无需下载数据。需要独立核验原始 blob 时，可在项目根目录执行：

```sh
git clone https://github.com/json-schema-org/JSON-Schema-Test-Suite .repos/json-schema
moon run --target wasm scripts/import_schema_directory.mbtx
```

若已有该克隆，直接运行第二条。脚本从固定提交导出完整目录，并逐个比对 `git hash-object` 和提交中的 blob ID，输出来源清单；不会修改上游克隆。克隆目录不进入源码包。

真实提交的可比较变更与 Git diff 相符。这仅说明这两组样本上的结果，不是通用准确率评估。JSON Patch 的错误文本是被选择的预期字段，因此纯错误文案变化也会触发复核；是否构成实际语义改变由维护者判断。缺少稳定 ID、使用内容身份和缺字段会降低可确定配对的数量，这是显式诊断，不用全绿掩盖。
