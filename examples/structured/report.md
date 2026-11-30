# MoonPortSync · <code>Object keys + tuples + directory snapshots (synthetic)</code>

上游版本：<code>v1</code> → <code>v2</code>

| 旧版用例 | 新版用例 | 行为变化 | 配对待定 | 未变化 | 诊断 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 3 | 4 | 2 | 0 | 2 | 0 |

此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。

**状态：需要复核。**

## <code>expected_changed</code> · <code>["basic.json","Level 1","{x}"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>{"group":{"x":"hello world"},"case":"{x}"}</code> | <code>{"group":{"x":"hello world"},"case":"{x}"}</code> |
| 预期 | <code>"hello+world"</code> | <code>"hello%20world"</code> |
| 位置 | <code>old/basic.json#/Level 1/testcases/0</code> | <code>new/basic.json#/Level 1/testcases/0</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/expected</code> | <code>"hello+world"</code> | <code>"hello%20world"</code> |

- [ ] 没有本地映射；补充测试或记录明确的跳过理由。

## <code>added</code> · <code>["nested/extra.json","Level 1","{+x}"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | — | <code>{"group":{"x":"a/b"},"case":"{+x}"}</code> |
| 预期 | — | <code>"a/b"</code> |
| 位置 | <code>—</code> | <code>new/nested/extra.json#/Level 1/testcases/1</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | — | <code>{"group":{"x":"a/b"},"case":"{+x}"}</code> |
| <code>/expected</code> | — | <code>"a/b"</code> |

- [ ] 没有本地映射；补充测试或记录明确的跳过理由。
