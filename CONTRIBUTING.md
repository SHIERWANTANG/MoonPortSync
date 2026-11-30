# 开发约定

代码格式遵循当前 MoonBit 工具链；公共类型归根包，参数解析归 `cli`，宿主 I/O 归 `cmd/main`。不要把比较逻辑放进 JavaScript FFI。

```sh
moon fmt
moon fmt scripts/verify.mbtx scripts/refresh_reports.mbtx
moon check --deny-warn
moon test --deny-warn
moon test --target wasm --deny-warn
moon run --target wasm scripts/verify.mbtx
```

行为修改需有回归测试。先写预期，再改实现。预期报告只在格式或行为确实改变时更新，审查 `examples/*/report.md` 差异。公共接口以编译生成的 `pkg.generated.mbti` 为准，不手动编辑。

添加真实数据时，保留完整提交、原路径、许可和校验值；不要将人工注入的修改包装成上游历史。新增配置键应同时更新配置参考、校验逻辑和测试。提交 PR 时写明触发场景、前后结果及已执行的验收命令。

本仓库自动化使用 `.mbtx`。2026-11-26 工具链要求脚本 import 放在 `----` frontmatter 中，异步进程与文件 API 已内置于 `moonbitlang/core/async`。
