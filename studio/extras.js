// Read the already indexed pretty-printed row. Its raw JSON tokens retain
// precision for values that are not representable by a JavaScript Number.
function flatRow(r, n) {
  const path = n ? r.newPath : r.oldPath;
  if (!r.path && (n ? r.after : r.before) === undefined) return { fields: new Map(), number: null };
  const prefix = '/' + path.split('/')[1],
    src = indices[n];
  const bounds = src.index.get(prefix);
  if (!bounds || bounds.end - bounds.start > 300) return null;
  const fields = new Map();
  for (let i = bounds.start + 1; i < bounds.end; i++) {
    const pair = /^\s*("(?:[^"\\]|\\.)*")\s*:\s*(.*)$/.exec(src.lines[i]);
    if (!pair || /^[\[{]/.test(pair[2])) return null;
    fields.set(JSON.parse(pair[1]), pair[2].replace(/,$/, ''));
  }
  return { fields, number: Number(prefix.slice(1)) + 1 };
}
function cellText(value) {
  if (value === undefined) return '<span class="absent">缺失</span>';
  if (value === '""') return '<span class="absent">空文本</span>';
  if (value.startsWith('"')) return esc(JSON.parse(value));
  return highlight(value);
}
function integerDifference(a, b) {
  const integer = (v) => v && /^"?(0|-?[1-9]\d{0,23})"?$/.exec(v)?.[1];
  const old = integer(a),
    now = integer(b);
  if (!old || !now) return '';
  const difference = BigInt(now) - BigInt(old);
  return difference ? (difference > 0 ? ' +' : ' ') + difference.toString() : '';
}
function tableView(r) {
  const x = flatRow(r, 0),
    y = flatRow(r, 1);
  if (!x || !y) return '';
  const keys = new Set([...x.fields.keys(), ...y.fields.keys()]);
  const related = new Map(rows.filter((item) => item.row === r.row).map((item) => [item.path, item]));
  const body = [...keys]
    .map((k) => {
      const a = x.fields.get(k),
        b = y.fields.get(k),
        key = pointer(k);
      const change = r.path ? related.get(key) : r;
      const active = change === r;
      const mark = change
        ? change.ignored
          ? '忽略'
          : !accepted(change)
            ? '保留'
            : labels[change.kind] + (change.kind === 'modified' ? integerDifference(a, b) : '')
        : '';
      const goto =
        active || !change
          ? ''
          : `<button class="mini flat" data-act="column" data-value="${change.i}">${esc(mark)}${icon('right')}</button>`;
      return `<tr class="${active ? 'current' : ''}"><th>${esc(k)}${key === q.key ? '<span class="keymark">主键</span>' : ''}</th><td>${cellText(a)}</td><td>${cellText(b)}</td><td>${goto || esc(mark) || '—'}</td></tr>`;
    })
    .join('');
  return `<div class="sheet"><table><thead><tr><th>列名</th><th>旧版 ${x.number ? '· 第 ' + x.number + ' 条' : ''}</th><th>新版 ${y.number ? '· 第 ' + y.number + ' 条' : ''}</th><th>变化</th></tr></thead><tbody>${body}</tbody></table></div>`;
}
let patchDraft;
async function patchDialog() {
  const undo = tab === 'patch' && reverse;
  const left = isTest() ? '{"status":"pending"}' : undo ? await artifact('merged') : result.left;
  const right = isTest()
    ? '[{"op":"replace","path":"/status","value":"paid"}]'
    : await artifact(undo ? 'undo' : 'patch');
  patchForm({
    ...blank('test'),
    ln: undo ? 'merged.json' : 'baseline.json',
    rn: undo ? 'rollback.patch.json' : 'forward.patch.json',
    left,
    right,
  });
}
function patchForm(data) {
  draft = { ...data };
  openModal(
    '补丁试跑',
    `<div class="hint">${icon('shield')}支持 add、remove、replace 和 test。操作只作用于内存副本，任一步失败都不会导出部分结果。请确认原始数据与生成补丁时一致。</div>
    <div class="inputs">${inputPane('left', '原始数据')}${inputPane('right', '补丁')}</div>`,
    submit('apply', '试跑补丁'),
    true,
    'patch',
  );
  $('left').value = data.left;
  $('right').value = data.right;
  $('leftName').textContent = data.ln;
  $('rightName').textContent = data.rn;
}
async function applyPatch() {
  readDraft();
  patchDraft = { ...draft };
  for (const s of [patchDraft.left, patchDraft.right]) {
    if (new Blob([s]).size > 5 * 1024 ** 2)
      throw new Error('单份输入上限为 5 MiB，请在命令行使用 --apply');
  }
  const button = document.querySelector('[data-act=apply]');
  button.disabled = true;
  try {
    const output = await invoke(patchDraft, 'apply');
    if (!button.isConnected || !$('dialog').open) return;
    openModal(
      '补丁执行成功',
      `<div class="hint">${icon('done')}全部步骤已在副本中完成。请核对结果，原始文件保持不变。</div>
      <textarea id="patch-output" readonly spellcheck="false" rows="16" aria-label="执行结果"></textarea>`,
      '<button data-act="patch-edit">返回编辑</button><button class="primary" data-act="save-applied">下载结果 JSON</button>',
      true,
      'patch',
    );
    $('patch-output').value = output;
  } finally {
    button.disabled = false;
  }
}
