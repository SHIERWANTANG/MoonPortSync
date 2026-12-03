# 日期测试都通过了，为什么还要改？

这个示例里有一个用 MoonBit 写的小日期解析器。它沿用了原项目 v1.0 的规则，允许月份和日期只写一位。现在要跟进 v1.1，看看哪条本地测试需要改。

装好 MoonBit 工具链和 Node.js 22 或更新版本，在 MoonPortSync 仓库根目录运行下面两条命令。演示数据已经随仓库提供，也可以直接打开[完整报告](../examples/demo/report.md)。

## 先跑本地测试

```sh
moon test examples/demo/local_port
```

4 项测试全部通过。打开第一条测试，可以看到它把 `2026-2-9` 传给解析器，并要求返回 `true`。这条测试通过，说明本地代码确实接受这个日期。[本地测试](../examples/demo/local_port/date_test.mbt#L4)

## 看新版对同一个日期有什么要求

```sh
moon run cmd/main -- --config examples/demo/config.json --output report.md
```

打开仓库根目录的 `report.md`。第一条是 `date/non-padded`。同一个日期有三份记录可供对照。

| 记录 | 对 `2026-2-9` 的要求 |
| --- | --- |
| 原项目 v1.0 | 接受（`true`） |
| 原项目 v1.1 | 拒绝（`false`） |
| 本地测试记录 | 接受（`true`），上次核对的是 v1.0 |

测试能通过，是因为解析器和测试都沿用了旧规则。报告里的 `old.json#/0`、`new.json#/0` 指向两个版本的第一条用例。`local_port/date_test.mbt:4` 是维护者在本地清单里登记的测试位置。[旧版用例](../examples/demo/old.json) · [新版用例](../examples/demo/new.json) · [本地清单](../examples/demo/local.json)

## 维护者接下来做什么

要跟进 v1.1，就把这条测试改为要求拒绝 `2026-2-9`，再修改解析器，让本地测试通过。随后把清单中这条用例记为已移植（`ported`），填上实际测试位置、输入、预期 `false` 和已核对版本 `v1.1`。重跑比较，这条变化会保留，旁边的复选框会显示已完成。[已核对记录的写法](CONFIGURATION.md#本地清单)

演示报告共有 6 条变化。其中 `date/timezone` 先前因仅支持 UTC 而跳过，升级时需要重新判断这个理由是否仍成立。`date/name-only` 只登记了本地测试位置，要打开测试才能知道它断言了什么。

## 有时间再看一个真实项目

JSON Patch 的历史测试里，有一条用例要把 `{"foo":null}` 中的 `foo` 设为 `1`。旧版预期报错，新版预期成功并得到 `{"foo":1}`。这条用例在两版文件里都是第 6 条。报告还列出 18 条提示，指向两个版本中按配置读不到所需字段的记录。[JSON Patch 报告](../examples/json-patch/report.md)

如果想看哪些改动可以忽略，打开排版示例。它调整了缩进、对象字段顺序，还把 `1000` 写成 `1e3`，结果是 0 条行为变化。[排版示例报告](../examples/formatting/report.md)
