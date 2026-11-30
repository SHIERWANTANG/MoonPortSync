# MoonPortSync · <code>JSON Patch · add replaces existing null-valued field</code>

上游版本：<code>f4962be7813732a1fc06e01d17c316ac79226733</code> → <code>a27a73cc6269f1d9277459bf1b8d2e0595945f86</code>

| 旧版用例 | 新版用例 | 行为变化 | 未变化 | 诊断 |
| ---: | ---: | ---: | ---: | ---: |
| 51 | 51 | 1 | 41 | 18 |

此报告比较上游快照与维护者记录，不执行本地测试，也不证明移植正确性。

## <code>expected_changed</code> · <code>[{"foo":null},[{"op":"add","path":"/foo","value":1e0}]]</code>

| 证据 | 旧上游 | 新上游 |
| --- | --- | --- |
| 输入 | <code>{"/doc":{"foo":null},"/patch":[{"op":"add","path":"/foo","value":1}]}</code> | <code>{"/doc":{"foo":null},"/patch":[{"op":"add","path":"/foo","value":1}]}</code> |
| 预期 | <code>{"/error":"'add' target already set"}</code> | <code>{"/expected":{"foo":1}}</code> |
| 位置 | <code>old.json#/5</code> | <code>new.json#/5</code> |

- [ ] 没有本地映射；补充测试或记录明确的跳过理由。

## 需要人工复核的诊断

- [ ] <code>invalid_case</code> <code>[{"foo":null},[{"op":"test","path":"/foo","value":null}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/37</code>
- [ ] <code>invalid_case</code> <code>[{"foo":{"bar":2e0,"foo":1e0}},[{"op":"test","path":"/foo","value":{"bar":2e0,"foo":1e0}}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/38</code>
- [ ] <code>invalid_case</code> <code>[{"foo":[{"bar":2e0,"foo":1e0}]},[{"op":"test","path":"/foo","value":[{"bar":2e0,"foo":1e0}]}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/39</code>
- [ ] <code>invalid_case</code> <code>[{"foo":{"bar":[1e0,2e0,5e0,4e0]}},[{"op":"test","path":"/foo","value":{"bar":[1e0,2e0,5e0,4e0]}}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/40</code>
- [ ] <code>missing_id</code> <code>Missing ID field at /doc</code>
  - <code>old.json#/42</code>
- [ ] <code>invalid_case</code> <code>[{"foo":1e0},[{"op":"test","path":"","value":{"foo":1e0}}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/43</code>
- [ ] <code>invalid_case</code> <code>[{"":1e0},[{"op":"test","path":"/","value":1e0}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/44</code>
- [ ] <code>invalid_case</code> <code>[{"":0," ":7e0,"a/b":1e0,"c%d":2e0,"e^f":3e0,"foo":["bar","baz"],"g&#124;h":4e0,"i\\j":5e0,"k\"l":6e0,"m~n":8e0},[{"op":"test","path":"/foo","value":["bar","baz"]},{"op":"test","path":"/foo/0","value":"bar"},{"op":"test","path":"/","value":0},{"op":"test","path":"/a~1b","value":1e0},{"op":"test","path":"/c%d","value":2e0},{"op":"test","path":"/e^f","value":3e0},{"op":"test","path":"/g&#124;h","value":4e0},{"op":"test","path":"/i\\j","value":5e0},{"op":"test","path":"/k\"l","value":6e0},{"op":"test","path":"/ ","value":7e0},{"op":"test","path":"/m~0n","value":8e0}]]: No configured fields are present: /expected, /error</code>
  - <code>old.json#/45</code>
- [ ] <code>missing_id</code> <code>Missing ID field at /doc</code>
  - <code>old.json#/50</code>
- [ ] <code>invalid_case</code> <code>[{"foo":null},[{"op":"test","path":"/foo","value":null}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/37</code>
- [ ] <code>invalid_case</code> <code>[{"foo":{"bar":2e0,"foo":1e0}},[{"op":"test","path":"/foo","value":{"bar":2e0,"foo":1e0}}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/38</code>
- [ ] <code>invalid_case</code> <code>[{"foo":[{"bar":2e0,"foo":1e0}]},[{"op":"test","path":"/foo","value":[{"bar":2e0,"foo":1e0}]}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/39</code>
- [ ] <code>invalid_case</code> <code>[{"foo":{"bar":[1e0,2e0,5e0,4e0]}},[{"op":"test","path":"/foo","value":{"bar":[1e0,2e0,5e0,4e0]}}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/40</code>
- [ ] <code>missing_id</code> <code>Missing ID field at /doc</code>
  - <code>new.json#/42</code>
- [ ] <code>invalid_case</code> <code>[{"foo":1e0},[{"op":"test","path":"","value":{"foo":1e0}}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/43</code>
- [ ] <code>invalid_case</code> <code>[{"":1e0},[{"op":"test","path":"/","value":1e0}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/44</code>
- [ ] <code>invalid_case</code> <code>[{"":0," ":7e0,"a/b":1e0,"c%d":2e0,"e^f":3e0,"foo":["bar","baz"],"g&#124;h":4e0,"i\\j":5e0,"k\"l":6e0,"m~n":8e0},[{"op":"test","path":"/foo","value":["bar","baz"]},{"op":"test","path":"/foo/0","value":"bar"},{"op":"test","path":"/","value":0},{"op":"test","path":"/a~1b","value":1e0},{"op":"test","path":"/c%d","value":2e0},{"op":"test","path":"/e^f","value":3e0},{"op":"test","path":"/g&#124;h","value":4e0},{"op":"test","path":"/i\\j","value":5e0},{"op":"test","path":"/k\"l","value":6e0},{"op":"test","path":"/ ","value":7e0},{"op":"test","path":"/m~0n","value":8e0}]]: No configured fields are present: /expected, /error</code>
  - <code>new.json#/45</code>
- [ ] <code>missing_id</code> <code>Missing ID field at /doc</code>
  - <code>new.json#/50</code>
