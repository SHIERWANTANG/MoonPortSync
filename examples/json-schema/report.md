# MoonPortSync · <code>JSON Schema draft7 · historical type tests</code>

上游版本：<code>240fbf6db667a1a3716aa6c0235b14a298d8c454</code> → <code>71f55b36be0d404804023b433f745e46af07b1ae</code>

| 旧版用例 | 新版用例 | 行为变化 | 未变化 | 诊断 |
| ---: | ---: | ---: | ---: | ---: |
| 78 | 79 | 1 | 78 | 0 |

此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。

## <code>added</code> · <code>["integer type matches integers","a float with zero fractional part is an integer"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | — | <code>{"group":{"type":"integer"},"case":1.0}</code> |
| 预期 | — | <code>true</code> |
| 位置 | <code>—</code> | <code>new.json#/0/tests/1</code> |

- [ ] 没有本地映射；补充测试或记录明确的跳过理由。
