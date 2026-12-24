# MoonPortSync · 离线数据对比与测试同步工作台

当前版本 **v0.3.1** · [更新记录](CHANGELOG.md) · [验证结果](docs/VALIDATION.md)

订单金额从数字 `299.00` 变成了字符串 `"299.00"`。页面上看起来一样，结账时的加法却可能变成字符串拼接。MoonPortSync 能在两版接口返回值中定位这处变化，让你保留金额的旧类型、采用其他修改，再试跑合并和回退补丁。

**第一次用，下载并双击 [MoonPortSync.html](MoonPortSync.html)。** 页面自带四组可编辑示例。在仓库网页查看文件时请选择下载原文件，再用浏览器打开。只需这一个文件，可断网使用。数据在本机处理。

![订单接口升级示例。左侧按变更分类，右侧定位金额的类型变化](docs/studio.png)

## 先试一次选择性合并

1. 在默认的「订单接口升级」中选中 `order.total`，点「保留旧版」。切到「合并预览」，金额仍为数字，订单状态已变为 `paid`。
2. 打开「JSON Patch」，点「试跑补丁」。再切到「回退补丁」试跑一次，核对能否恢复旧值。整个过程只操作内存中的副本。
3. 选择「导出结果 → 保存工作台副本」。重新打开下载的 HTML，数据、规则和取舍都还在。**副本含两份完整输入**，分享前请检查敏感信息。

| 想解决的问题 | 用哪个工具 | 能带走什么 |
| --- | --- | --- |
| 接口字段删了哪些，测试环境和生产环境差在哪 | JSON 对比，可忽略 `/requestId`、`/items/*/updatedAt` 等路径 | 合并 JSON、变更报告和双向补丁 |
| 导出表顺序变了，哪些商品的库存真的变了 | 表格对账，按唯一的商品编号对齐 CSV、TSV、JSONL 或 JSON 数组 | 逐列对照、合并 CSV、合并 JSON |
| 本地测试全绿，上游是否改了预期 | 测试同步，按用例 ID 关联输入、预期与本地断言位置 | 复核清单、待核对模板和报告 |
| 补丁能否应用，哪一步会失败 | 补丁试跑，支持 `add`、`remove`、`replace`、`test` | 本地预览、结果 JSON 或失败步骤 |

点「新建对比」即可粘贴或拖入数据。Excel 可直接复制带表头的区域，粘贴后选择 TSV。工作台单份输入最多 5 MiB，测试目录请使用命令行。删除和类型变化只是风险线索，测试复核需要维护者实际运行测试。[使用说明与边界](docs/STUDIO.md)

## 直接在命令行比较

使用 MoonBit 工具链和 Node.js 22 或以上版本，在仓库根目录运行以下命令。

```sh
moon run cmd/main -- --old examples/studio/orders-v1.json --new examples/studio/orders-v2.json --ignore /requestId --format patch --output forward.json
moon run cmd/main -- --old examples/studio/orders-v1.json --apply forward.json --output merged.json
moon run cmd/main -- --old examples/studio/inventory-old.csv --new examples/studio/inventory-new.csv --key /sku --output inventory.md
```

## 核对移植测试

安装 MoonBit 工具链和 Node.js 22 或以上版本。解压源码，在含有 `moon.mod` 的目录打开终端，运行下面这条命令。示例数据和配置都在包里。[安装 MoonBit](https://www.moonbitlang.com/download) · [安装 Node.js](https://nodejs.org/en/download)

```sh
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

在当前目录打开 **`report.md`**。日期示例共有 6 处变化，下表摘出两条。

| 测试输入 | 旧版要求 | 新版要求 |
| --- | --- | --- |
| `2026-2-9` | 接受这个日期 | 拒绝这个日期 |
| `2026-13-01` | 没有这条用例 | 新增用例，要求拒绝 |

第一条的本地测试仍要求“接受”。报告指向清单里登记的 `local_port/date_test.mbt:4`，打开就能找到要改的断言。第二条提醒维护者补测“月份为 13”的情况。[本地日期测试](examples/demo/local_port/date_test.mbt#L4)

## 项目接入方式

| 入口 | 用它做什么 |
| --- | --- |
| **命令行工具** `cmd/main` | 用 `--old` 和 `--new` 直接比较文件，或用 `--config` 读取测试文件和目录。默认输出 Markdown，另可输出机器可读 JSON。 |
| **MoonBit 比较库** | 用 `read_data`、`diff_data`、`apply_data_patch` 处理通用数据。用 `compare_texts`、`compare_files` 和 `local_template` 接入测试项目。[通用比较示例](data_test.mbt) · [测试同步示例](sync_test.mbt#L7) |

命令行还可以用 `--init-local` 生成待填写的本地测试清单。要在代码合并前提醒维护者处理遗漏，可在自动检查中使用 `--fail-on-review`。[本地清单的写法](docs/CONFIGURATION.md#本地清单) · [自动检查与退出码](docs/CONFIGURATION.md#输出与退出码)

## 换成自己的测试数据

把原项目的旧版、新版测试数据分别保存为 `old.json` 和 `new.json`，再用 `config.json` 指定要比较的文件和字段。两版用同一个用例编号配对，即使调整了用例顺序也能找到同一条测试。基本比较只需这三个文件。[可直接复制的文件内容](docs/CONFIGURATION.md#第一次接入)

假设这三个文件放在 MoonPortSync 旁边的 `my-port` 目录，回到 MoonPortSync 目录运行下面这条命令。

```sh
moon run cmd/main -- --config ../my-port/config.json --output ../my-port/report.md
```

## 真实项目示例

- **JSON Schema** 的两版测试目录各有 882 条记录。报告列出 1 条新增、1 条删除，另列 4 条用例编号重复的提示，附上对应文件和位置。[完整目录报告](examples/json-schema-directory/report.md)
- **JSON Patch** 有一条历史用例，同样的补丁在旧版应该报错，在新版应该成功。报告把两种预期并排列出。[历史用例报告](examples/json-patch/report.md)

[工作台指南](docs/STUDIO.md) · [测试演示](docs/DEMO.md) · [接入配置](docs/CONFIGURATION.md) · [验证记录](docs/VALIDATION.md) · [实现原理](docs/ARCHITECTURE.md) · [数据来源](THIRD_PARTY_NOTICES.md) · [MIT 许可](LICENSE)

历史参赛材料保留 v0.2.3 当时的功能范围。[项目申报书](docs/SUBMISSION.md) · [一页申报书（PDF）](docs/MoonPortSync-brief.pdf)
