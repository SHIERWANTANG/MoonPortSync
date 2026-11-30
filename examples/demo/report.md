# MoonPortSync · <code>Date parser port · 演示数据</code>

上游版本：<code>v1.0</code> → <code>v1.1</code>

| 旧版用例 | 新版用例 | 行为变化 | 配对待定 | 未变化 | 诊断 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 6 | 6 | 6 | 0 | 1 | 0 |

此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。

**状态：需要复核。**

## <code>expected_changed</code> · <code>["date/non-padded"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>"2026-2-9"</code> | <code>"2026-2-9"</code> |
| 预期 | <code>true</code> | <code>false</code> |
| 位置 | <code>old.json#/0</code> | <code>new.json#/0</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/expected</code> | <code>true</code> | <code>false</code> |

本地位置：<code>local_port/date_test.mbt:4</code>；已核对版本：<code>v1.0</code>；本地预期：<code>true</code>

- [ ] 本地记录仍为不同预期；修改并运行本地测试。

## <code>input_and_expected_changed</code> · <code>["date/timezone"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>"2026-02-09T12:00+09:00"</code> | <code>"2026-02-09T12:00+08:00"</code> |
| 预期 | <code>"2026-02-09T03:00Z"</code> | <code>"2026-02-09T04:00Z"</code> |
| 位置 | <code>old.json#/3</code> | <code>new.json#/3</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | <code>"2026-02-09T12:00+09:00"</code> | <code>"2026-02-09T12:00+08:00"</code> |
| <code>/expected</code> | <code>"2026-02-09T03:00Z"</code> | <code>"2026-02-09T04:00Z"</code> |

本地位置：<code>未提供</code>；已核对版本：<code>v1.0</code>；本地预期：—

跳过理由：<code>当前移植仅支持 UTC，时区转换暂未实现</code>

- [ ] 已跳过用例发生变化；重新核对跳过理由。

## <code>expected_changed</code> · <code>["date/name-only"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>"2026-02-30"</code> | <code>"2026-02-30"</code> |
| 预期 | <code>true</code> | <code>false</code> |
| 位置 | <code>old.json#/4</code> | <code>new.json#/4</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/expected</code> | <code>true</code> | <code>false</code> |

本地位置：<code>local_port/date_test.mbt:22</code>；已核对版本：<code>v1.0</code>；本地预期：—

- [ ] 上游内容改变，待核对本地测试（未记录本地预期）。

## <code>input_changed</code> · <code>["date/leap"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>"2024-02-29"</code> | <code>"2028-02-29"</code> |
| 预期 | <code>true</code> | <code>true</code> |
| 位置 | <code>old.json#/1</code> | <code>new.json#/1</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | <code>"2024-02-29"</code> | <code>"2028-02-29"</code> |

本地位置：<code>local_port/date_test.mbt:12</code>；已核对版本：<code>v1.0</code>；本地预期：<code>true</code>

- [ ] 预期记录一致；仍需核对输入并确认新版本。

## <code>removed</code> · <code>["date/legacy"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>"26-02-09"</code> | — |
| 预期 | <code>true</code> | — |
| 位置 | <code>old.json#/2</code> | <code>—</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | <code>"26-02-09"</code> | — |
| <code>/expected</code> | <code>true</code> | — |

本地位置：<code>local_port/date_test.mbt:17</code>；已核对版本：<code>v1.0</code>；本地预期：<code>true</code>

- [ ] 上游用例已删除；核对本地映射的去留。

## <code>added</code> · <code>["date/new-case"]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | — | <code>"2026-13-01"</code> |
| 预期 | — | <code>false</code> |
| 位置 | <code>—</code> | <code>new.json#/2</code> |

字段变化摘要（最多 20 项；数组按下标比较）：

| 路径 | 旧值 | 新值 |
| --- | --- | --- |
| <code>/input</code> | — | <code>"2026-13-01"</code> |
| <code>/expected</code> | — | <code>false</code> |

- [ ] 没有本地映射；补充测试或记录明确的跳过理由。
