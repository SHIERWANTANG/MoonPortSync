# MoonPortSync · JSON 测试用例对比工具

MoonPortSync 是一个命令行工具。把**同一项目旧版和新版的 JSON 测试数据**交给它，就能得到一份**变更报告**，看出哪些用例新增或删除、哪些换了输入、哪些改了预期结果。

如果你把一个开源库移植到了 MoonBit，本地测试可能还在按原库的旧规则通过。这份报告能帮你决定该补哪条测试、该改哪个预期。再提供一份本地测试清单，就能在同一份报告里看到自己登记的测试位置和上次核对的结果。

[直接看示例报告](examples/demo/report.md) · [下载 v0.2.3 源码 ZIP](https://github.com/SHIERWANTANG/MoonPortSync/archive/refs/tags/v0.2.3.zip) · [接入自己的项目](docs/CONFIGURATION.md#第一次接入)

## 快速开始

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

## 仓库里有哪些工具

| 入口 | 用它做什么 |
| --- | --- |
| **命令行工具** `cmd/main` | 从文件或目录读取用例，生成 Markdown 报告。加 `--format json` 可将结果交给其他程序。 |
| **MoonBit 比较库** | 在自己的 MoonBit 程序里调用 `compare_texts` 比较 JSON 文本，或用 `compare_files` 比较多份文件的内容，直接取得 `Report`。[可运行的调用示例](sync_test.mbt#L7) |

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

[演示步骤](docs/DEMO.md) · [项目申报书](docs/SUBMISSION.md) · [一页申报书（PDF）](docs/MoonPortSync-brief.pdf) · [验证记录](docs/VALIDATION.md) · [实现原理](docs/ARCHITECTURE.md) · [数据来源](THIRD_PARTY_NOTICES.md) · [MIT 许可](LICENSE)
