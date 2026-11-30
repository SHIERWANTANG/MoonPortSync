# MoonPortSync · <code>JSON Schema draft7 · historical type tests</code>

上游版本：<code>240fbf6db667a1a3716aa6c0235b14a298d8c454</code> → <code>71f55b36be0d404804023b433f745e46af07b1ae</code>

| 旧版用例 | 新版用例 | 行为变化 | 配对待定 | 未变化 | 诊断 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 78 | 79 | 1 | 0 | 78 | 0 |

此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。

**状态：需要复核。**

## <code>added</code> · <code>["integer type matches integers","a float with zero fractional part is an integer"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | — | <code>{"group":{"type":"integer"},"case":1.0}</code> |
| 预期 | — | <code>true</code> |
| 位置 | <code>—</code> | <code>new.json#/0/tests/1</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | — | <code>{"group":{"type":"integer"},"case":1.0}</code> |
| <code>/expected</code> | — | <code>true</code> |

本地位置：<code>未提供</code>；已核对版本：<code>未记录</code>；本地预期：<code>true</code>

- [ ] 已登记待移植；完成测试后再确认。
