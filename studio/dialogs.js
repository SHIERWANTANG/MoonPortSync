let draft,
  dialogType = '';
function openModal(title, body, buttons = '', wide = false, type = '') {
  const d = $('dialog');
  draftEdited = false;
  dialogType = type;
  d.className = wide ? 'wide' : '';
  d.innerHTML = `<div class="modal-title"><h2 id="modal-title">${esc(title)}</h2><div class="grow"></div>${ib('close', 'close', '关闭')}</div><div class="modal-body">${body}</div><div class="error" role="alert" id="error" hidden></div>${buttons ? '<div class="foot">' + buttons + '</div>' : ''}`;
  d.setAttribute('aria-labelledby', 'modal-title');
  if (!d.open) d.showModal();
}
const submit = (act, label) =>
  `<button class="flat" data-act="close">取消</button><button class="primary" data-act="${act}">${label}</button>`;
function modePicker(mode) {
  return `<div class="modes">${Object.entries(modes)
    .map(
      ([k, [ic, label]]) =>
        `<button class="${k === mode ? 'chosen' : ''}" data-act="mode" data-value="${k}">${icon(ic)}${label}</button>`,
    )
    .join('')}</div>`;
}
function inputPane(side, caption) {
  const left = side === 'left',
    label = caption || (left ? '旧版' : '新版'),
    fmt = left ? draft.lf : draft.rf;
  const formats = draft.mode === 'test' ? ['json'] : ['json', 'csv', 'tsv', 'jsonl'];
  return `<div class="input-box" data-side="${side}">
    <div class="row"><b>${label}</b><select id="${side}Fmt" aria-label="${label}格式">${formats.map((k) => `<option value="${k}" ${k === fmt ? 'selected' : ''}>${k.toUpperCase()}</option>`).join('')}</select>
    <div class="grow"></div><button data-act="pretty" data-value="${side}" class="flat" ${fmt === 'json' ? '' : 'hidden'}>格式化</button>
    <button data-act="pick" data-value="${side}">${icon('upload')}打开文件</button></div>
    <textarea id="${side}" aria-label="${label}数据" spellcheck="false" autocapitalize="off" placeholder="粘贴${label}数据，或将文件拖到这里"></textarea>
    <div class="row"><span class="filename truncate" id="${side}Name"></span><span class="grow"></span><button data-act="clear" class="flat" data-value="${side}">清空</button></div>
    </div>`;
}
let columnRequest = 0;
function updateColumns() {
  const field = $('rowKey');
  if (!field || !draft) return;
  const seq = ++columnRequest;
  const sample = { ...draft };
  if ($('left'))
    Object.assign(sample, {
      left: $('left').value,
      right: $('right').value,
      lf: $('leftFmt').value,
      rf: $('rightFmt').value,
    });
  if (!sample.left && !sample.right) {
    $('columns').hidden = true;
    $('columns').replaceChildren();
    return;
  }
  invoke(sample, 'columns')
    .then((keys) => {
      if (field !== $('rowKey') || seq !== columnRequest) return;
      const list = $('columns');
      list.hidden = !keys.length;
      list.replaceChildren(new Option('从列名选择', ''), ...keys.map((k) => new Option(k, pointer(k))));
    })
    .catch(() => {
      if (field === $('rowKey') && seq === columnRequest) $('columns').hidden = true;
    });
}
function ruleFields() {
  if (draft.mode === 'test')
    return `<div class="inputs">${['config', 'mapping'].map((key, i) => `<div class="input-box"><div class="row"><b>${i ? '本地清单 · 选填' : '提取配置'}</b><div class="grow"></div><button data-act="pick" data-value="${key}">${icon('upload')}打开 JSON</button></div><textarea aria-label="${i ? '本地清单' : '提取配置'}" id="${key}" spellcheck="false"></textarea></div>`).join('')}</div>
    <p class="muted">每侧导入一份 JSON。配置中的文件名用于标注位置，请同步更新名称和版本号。清单独立填入，留空按空数组处理。</p>`;
  return `<div class="details">
    ${draft.mode === 'table' ? `<div class="field-row"><label for="rowKey">对齐主键</label><input id="rowKey" value="${esc(draft.key)}" placeholder="/sku"><select aria-label="选择主键列" id="columns" hidden></select></div><p class="muted">从首行的列名中选择，或填写唯一字段路径，如 /sku。行顺序不影响判断，CSV 和 TSV 单元格按文本读取。</p>` : ''}
    <label class="field">忽略路径 · 每行一条<textarea id="ignore" rows="3" spellcheck="false" placeholder="/requestId&#10;/items/*/updatedAt"></textarea></label>
    <p class="muted">使用 JSON Pointer，* 匹配一层。${draft.key ? '路径相对每条配对记录。' : '数组按下标对比。'}忽略项保留旧值，仍会显示在报告中。新加或删除的整块内容作为一项处理。</p>
  </div>`;
}
function fillRules() {
  updateColumns();
  if ($('config')) {
    $('config').value = draft.config;
    $('mapping').value = draft.mapping;
  }
  if ($('ignore')) $('ignore').value = draft.ignore.join('\n');
}
function readDraft() {
  if ($('project-name')) draft.title = $('project-name').value.trim();
  if ($('left')) {
    for (const side of ['left', 'right']) {
      const value = $(side).value;
      if (draft[side].replace(/\r\n?/g, '\n') !== value) draft[side] = value;
    }
    draft.lf = $('leftFmt').value;
    draft.rf = $('rightFmt').value;
  }
  if ($('rowKey')) draft.key = $('rowKey').value;
  if ($('ignore'))
    draft.ignore = [
      ...new Set(
        $('ignore')
          .value.split('\n')
          .filter((v) => v !== ''),
      ),
    ];
  if ($('config')) {
    draft.config = $('config').value;
    draft.mapping = $('mapping').value.trim() || '[]';
  }
}
function showTableHint() {
  if (!$('table-hint')) return;
  $('table-hint').hidden = !['leftFmt', 'rightFmt'].some((k) => $(k).value !== 'json');
}
function editor(data, side) {
  draft = { ...data };
  const test = data.mode === 'test',
    table = data.mode === 'table';
  openModal(
    data.left || data.right ? '编辑对比' : '新建对比',
    modePicker(data.mode) +
      (data.tableDrop
        ? '<div class="hint">已切换为表格对账，未沿用示例数据和忽略规则。请补充另一份文件并选择主键。</div>'
        : '') +
      `<label class="field">项目名称<input id="project-name" maxlength="100" value="${esc(data.title)}" placeholder="默认使用文件名"></label>
    ${data.mode === 'json' ? '<div class="hint" id="table-hint" hidden>按主键对齐记录可避免把行序变化当成数据变化。切换后会清空文档忽略规则。<button class="mini" data-act="mode" data-value="table">切换到表格对账</button></div>' : ''}
    <div class="inputs">${inputPane('left')}${inputPane('right')}</div>
    ${table ? ruleFields() : `<details id="extra"><summary>${test ? '提取配置与本地测试清单' : '忽略路径（可选）'}</summary>${ruleFields()}</details>`}`,
    `<span class="muted">${test ? '默认字段为 id、input 和 expected' : '支持粘贴或拖入 UTF-8 文件，单侧最多 5 MiB'}</span><div class="grow"></div>${submit('run', '开始对比')}`,
    true,
    'edit',
  );
  for (const k of ['left', 'right']) {
    $(k).value = data[k];
    $(k + 'Name').textContent = k === 'left' ? data.ln : data.rn;
  }
  fillRules();
  showTableHint();
  if (side) $(side).focus();
}
function rules() {
  draft = { ...q };
  openModal(
    isTest() ? '提取与清单' : '对比规则',
    ruleFields() +
      (!isTest() && keep.size ? '<p class="muted">更改主键后会重新配对，并重置逐项选择。</p>' : ''),
    submit('run', '应用规则'),
    isTest(),
    'rules',
  );
  fillRules();
}
async function runDraft() {
  readDraft();
  const next = { ...draft };
  delete next.tableDrop;
  if (next.mode === 'table' && !next.key.trim()) throw new Error('请填写用于对齐的主键路径，如 /sku');
  if (!next.left.trim() || !next.right.trim()) throw new Error('请提供旧版和新版两份数据');
  for (const value of [next.left, next.right, next.mapping, next.config]) {
    if (new Blob([value]).size > 5 * 1024 ** 2)
      throw new Error('离线工作台单份输入上限为 5 MiB，请改用命令行');
  }
  if (!next.title) next.title = next.ln + ' → ' + next.rn;
  if (next.mode !== 'test') {
    next.mapping = '[]';
    next.config = testConfig;
  }
  const retain =
    next.left === q.left &&
    next.right === q.right &&
    next.lf === q.lf &&
    next.rf === q.rf &&
    next.mode === q.mode &&
    next.key === q.key;
  const changed =
    !retain ||
    next.mapping !== q.mapping ||
    next.config !== q.config ||
    next.title !== q.title ||
    JSON.stringify(next.ignore) !== JSON.stringify(q.ignore);
  if (changed) next.sample = '';
  const dialog = $('dialog'),
    button = dialog.querySelector('[data-act=run]');
  button.disabled = true;
  button.textContent = '正在对比…';
  $('error').hidden = true;
  try {
    if (await loadData(changed ? next : q, { retain })) dialog.close();
  } finally {
    button.disabled = false;
    button.textContent = '重新对比';
  }
}
async function setFile(side, file) {
  if (!file) return;
  if (/\.(xlsx?|xlsm|ods)$/i.test(file.name))
    throw new Error('请从工作表复制带表头的单元格，粘贴后选择 TSV，或先另存为 UTF-8 CSV');
  if (file.size > 5 * 1024 ** 2) throw new Error('文件超过 5 MiB，请用命令行处理');
  let value;
  try {
    value = new TextDecoder('utf-8', { fatal: true }).decode(await file.arrayBuffer());
  } catch {
    throw new Error('无法读取文件，请选择 UTF-8 编码的文本');
  }
  if (!$('dialog').open) {
    const fmt = formatOf(file.name);
    if (q.mode === 'json' && q.sample && fmt !== 'json') {
      const fresh = blank('table');
      Object.assign(fresh, { lf: fmt, rf: fmt, ln: 'old.' + fmt, rn: 'new.' + fmt });
      editor({ ...fresh, tableDrop: true }, side);
    } else editor({ ...q, sample: '' }, side);
  }
  if (!$(side)) return;
  $(side).value = value;
  markDraftEdited();
  if (side === 'left' || side === 'right') {
    const fmt = draft.mode === 'test' ? 'json' : formatOf(file.name);
    $(side + 'Fmt').value = fmt;
    $(side + 'Name').textContent = file.name;
    draft[side === 'left' ? 'ln' : 'rn'] = file.name;
    draft[side] = value;
    $(side + 'Fmt').dispatchEvent(new Event('change', { bubbles: true }));
  }
}
function pick(side) {
  const el = document.createElement('input');
  el.type = 'file';
  el.accept = draft.mode === 'test' ? '.json' : '.json,.csv,.tsv,.jsonl,.ndjson,.txt';
  el.onchange = () => setFile(side, el.files[0]).catch(error);
  el.click();
}
function reviewDialog() {
  const r = rows[selected],
    removed = r.kind === 'removed';
  openModal(
    '登记复核',
    `<div class="mono">${esc(r.name)} · ${esc(result.version)}</div>
    ${removed ? '' : `<label class="field">处理方式<select id="decision"><option value="ported">已运行并通过</option><option value="skipped">本次跳过</option></select></label><label class="field"><span id="detailLabel">测试位置</span><input id="evidence" value="${esc(r.location || '')}" placeholder="tests/date_test.mbt:4"></label>`}
    <label class="confirm"><input type="checkbox" id="confirmed"><span>${removed ? '我已确认上游删除，并处理对应的本地测试。' : '我已按上述方式核对新版的输入与预期。同一 ID 的旧记录会在当前清单中替换。'}</span></label>
    <p class="muted">此处仅登记你的核对结果。工作台不会运行测试或写回原文件，请导出清单保存。</p>`,
    submit('record', '更新清单'),
  );
  if (!removed && r.reason && (r.status === 'skip_invalidated' || r.status === 'skip_confirmed')) {
    $('decision').value = 'skipped';
    $('decision').dispatchEvent(new Event('change', { bubbles: true }));
  }
}
function help(about = false) {
  openModal(
    about ? '关于 MoonPortSync' : '使用帮助',
    `<div class="help">
    <div><b>01　选择对比方式</b><p>JSON 对比适合接口和配置，数组按下标比较。表格对账按主键配对顶层记录，支持 CSV、TSV、JSONL 和 JSON 数组，主键值区分字符串和数字。测试同步可核对两版用例及本地测试记录。</p></div>
    <div><b>02　从示例换成自己的数据</b><p>点“新建对比”粘贴两版内容，或将文件拖到旧版和新版。Excel 可直接复制单元格并选择 TSV。编辑已有项目会沿用其规则，请检查忽略路径。</p></div>
    <div><b>03　筛选、取舍、导出</b><p>点击彩色分类筛选。默认采用所有未忽略变更。类型变化、删除标为风险提示，仍需人工判断。在合并预览里检查结果，正向补丁用于原始 JSON，回退补丁仅用于对应的合并结果。表格先转 JSON 数组，合并保留旧版行序。</p></div>
    <div><b>快捷键</b><p><kbd>/</kbd> 搜索　<kbd>J</kbd> 下一项　<kbd>K</kbd> 上一项　<kbd>?</kbd> 帮助　<kbd>Esc</kbd> 关闭</p></div>
    <div><b>本地处理与数据保存</b><p>计算在浏览器中的 MoonBit 代码内完成，无需联网。离开提醒由浏览器控制，页面不会自动保存。请用「保存工作台副本」保留进度。副本和报告可能包含敏感原值和已忽略项，请在分享前检查。</p></div>
    <details ${about ? 'open' : ''}><summary>MoonPortSync v0.3.1 · 开源许可</summary><pre class="mono">${esc(assets.license)}</pre></details>
  </div>`,
  );
}
