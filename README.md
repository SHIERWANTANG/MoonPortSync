# MoonPortSync

如果你用 MoonBit 重写了一个开源库，通常也会把原库的测试搬过来。**MoonPortSync 会在原库更新时，列出你需要回头检查的测试。**

仓库里的日期示例就有这样一条测试。旧版接受 `2026-2-9`，MoonBit 测试也写着“应该接受”。新版要求月和日补零，把这个输入改成了“应该拒绝”。再跑一遍本地测试，四项依然全部通过，因为它们检查的还是旧规则。

MoonPortSync 读取原项目（上游）新旧两版的 JSON 测试数据，列出哪些用例新增、删除，哪些改了输入或预期结果。如果你还记录了对应的本地测试，报告会把旧预期、新预期和本地记录放在一起。下面这行就取自日期示例。

| 输入 | 原库 v1.0 | 原库 v1.1 | 本地测试记录 |
| --- | --- | --- | --- |
| `"2026-2-9"` | 接受 | 拒绝 | 仍然接受，位置在 `local_port/date_test.mbt:4` |

这时就知道该打开哪条测试，检查日期解析器是否也要改，再用 `moon test` 验证。表中的位置由维护者登记。[查看这条测试](examples/demo/local_port/date_test.mbt#L4) · [看完整报告](examples/demo/report.md)

## 跑一遍日期示例

准备 MoonBit 工具链和 Node.js 22 或以上版本。下载源码并解压，在包含 `moon.mod` 的目录打开终端即可运行，例子用到的数据都在压缩包里。[下载 v0.2.1 源码 ZIP](https://github.com/SHIERWANTANG/MoonPortSync/archive/refs/tags/v0.2.1.zip) · [安装 MoonBit](https://www.moonbitlang.com/download)

也可以使用 Git 取得同一版本：

```sh
git clone --branch v0.2.1 https://github.com/SHIERWANTANG/MoonPortSync.git
cd MoonPortSync
```

**先运行移植库自己的测试。** 这一步会看到 4 个测试全部通过。

```sh
moon test examples/demo/local_port
```

**再比较原库的两个版本。** 这一步会在终端打印报告。

```sh
moon run cmd/main -- --config examples/demo/config.json
```

报告一共列出 6 处变化。第一条 `date/non-padded` 就是上表中的日期。另有一条时区用例，维护者曾以“只支持 UTC”为由跳过它。新版修改了这条用例的输入和预期，报告会把原来的跳过理由列出来，留给维护者判断它是否仍然适用。要把清单附在代码评审里，在命令末尾加 `--output report.md` 即可。

## 用自己的测试数据

最小的例子只需要三个文件，放在同一个目录。两份数据用同一个 `id` 标识这条日期测试，`expected` 写这一版要求的结果。

| 文件 | 可以直接使用的内容 |
| --- | --- |
| `old.json` | `[{"id":"date/non-padded","input":"2026-2-9","expected":true}]` |
| `new.json` | `[{"id":"date/non-padded","input":"2026-2-9","expected":false}]` |

第三个文件 `config.json` 告诉工具从哪里读数据，以及报告里该显示什么版本号。

```json
{
  "name": "my-port",
  "old": { "file": "old.json", "version": "v1" },
  "new": { "file": "new.json", "version": "v2" },
  "extract": { "cases": "/*" }
}
```

`/*` 表示逐条读取数组里的用例。假设这三个文件在 `my-port` 目录，和 `MoonPortSync` 并排放置，在 **MoonPortSync 仓库根目录**运行下面的命令，就能看到 1 条预期变化。

```sh
moon run cmd/main -- --config ../my-port/config.json
```

想在报告里看到**本地哪条测试已经跟进、哪条还要处理**，就在配置的顶层加入 `"local": "local.json"`，然后初始化一次。下面的命令根据新版用例生成一份待核对清单，每条的初始状态都是 `pending`。

```sh
moon run cmd/main -- --config ../my-port/config.json --init-local --output ../my-port/local.json
```

打开对应的 MoonBit 测试，核对输入和预期，按需修改并运行测试。确认通过后，在 `local.json` 的那条记录里填上测试位置 `location`、核对的版本 `reviewed_version`（本例为 `v2`），并将 `status` 改为 `ported`。预填的输入和预期要与刚刚验证过的内容相符。重新运行比较命令，这条变化就会在报告中打上勾。决定暂时跳过的用例也可以登记原因。[跳过、删除及其他配置示例](docs/CONFIGURATION.md)

配置里的输入路径从配置文件所在目录计算，命令行的 `--output` 从当前工作目录计算。

## 在真实测试集上能看到什么

| 已生成的报告 | 结果 |
| --- | --- |
| [JSON Patch](examples/json-patch/report.md) | 同样的补丁，旧测试要求报错，新测试要求成功。工具找到这条改变，也列出两版中共 18 条缺少比较所需字段的记录。 |
| [JSON Schema 完整 draft7 目录](examples/json-schema-directory/report.md) | 新旧两版各有 882 条记录，报告列出 1 条新增、1 条删除，以及 4 条用例标识重复的提示。 |
| [只改排版的对照](examples/formatting/report.md) | 调整字段顺序和空白、把 `1000` 写成 `1e3`，报告仍是 0 处变化。 |

两套公开测试集均取自固定的历史提交。示例里的本地处理记录由本项目编写，便于复现维护过程。[数据来源与许可](THIRD_PARTY_NOTICES.md) · [全部验证结果](docs/VALIDATION.md)

## 接入自动检查

需要在代码合并前拦下待办时，在 MoonPortSync 仓库里构建一次，再用 Node.js 运行命令：

```sh
moon build --target js --release
node _build/js/release/build/cmd/main/main.js --config ../my-port/config.json --fail-on-review
```

退出码 `0` 表示此次检查没有待办，`1` 表示还有变化要处理、用例配对待确认或记录要核查，`2` 表示配置、输入或文件读写出错。这个检查核对的是测试数据与维护记录。本地实现的实际表现仍由测试验证。

[三分钟演示](docs/DEMO.md) · [一页参赛说明（PDF）](docs/MoonPortSync-brief.pdf) · [配置与 JSON 输出](docs/CONFIGURATION.md) · [实现原理](docs/ARCHITECTURE.md) · [开发与测试](CONTRIBUTING.md) · [GitHub Actions](https://github.com/SHIERWANTANG/MoonPortSync/actions) · [MIT 许可](LICENSE)
