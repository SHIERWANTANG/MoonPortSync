const labels = {
  type: '类型',
  modified: '修改',
  added: '新增',
  removed: '删除',
  input_changed: '输入',
  expected_changed: '预期',
  input_and_expected_changed: '两者',
  candidate_added: '待定',
  candidate_removed: '待定',
  diagnostic: '诊断',
};
const hues = { type: '#f2a644', modified: '#588df2', added: '#27b588', removed: '#ef6b77' };
const symbols = { type: 'type', modified: 'edit', added: 'plus', removed: 'minus', diagnostic: 'warn' };
const statuses = {
  stale_expectation: '本地预期与新版不同，请检查断言并重新运行测试。',
  skip_invalidated: '用例已经变化，请重新判断原来的跳过理由是否成立。',
  pending: '已登记，等待移植。',
  unmapped: '还没有本地记录，请补测或说明跳过理由。',
  input_unreviewed: '本地输入缺失或不符，请核对测试输入。',
  expectation_unknown: '本地清单缺少预期，请核对本地断言。',
  version_unreviewed: '请按新版本重新核对本地测试。',
  removed_mapping: '上游已删除此用例，请确认如何处理本地测试。',
  removal_unreviewed: '删除记录和版本或当前上游不一致。',
  mapping_ambiguous: '本地 ID 重复，请先修复清单。',
  pairing_uncertain: '提取不完整，暂时无法确定新增或删除。请先解决诊断。',
  ported_confirmed: '已登记本地测试通过。',
  skip_confirmed: '已核对并登记跳过理由。',
  removal_confirmed: '已确认删除。',
  record_matches: '登记的预期匹配，仍需运行本地测试。',
};
let q,
  result,
  rows = [],
  order = [],
  indices,
  selected,
  filter = 'all',
  search = '',
  searching = false,
  tab = 'detail',
  keep = new Set(),
  preview = '',
  reverse = false,
  revision = 0,
  request = 0,
  previousReview;
// A checkpoint refers to a whole workspace, not just one exported report.
// Weak keys let switched projects and their input text be collected.
const checkpoints = new WeakMap();
let draftEdited = false;
function unsaved() {
  if (draftEdited && $('dialog').open) return true;
  if (!q) return false;
  const saved = checkpoints.get(q);
  return !saved || saved.size !== keep.size || [...keep].some((index) => !saved.has(index));
}
function warnBeforeUnload(event) {
  if (!unsaved()) return;
  event.preventDefault();
  event.returnValue = true;
}
function syncUnloadWarning() {
  if (unsaved()) window.addEventListener('beforeunload', warnBeforeUnload);
  else window.removeEventListener('beforeunload', warnBeforeUnload);
}
function markSaved() {
  checkpoints.set(q, new Set(keep));
  syncUnloadWarning();
}
const isTest = () => q.mode === 'test';
const accepted = (r) => !r.ignored && !keep.has(r.i);
const resolved = (r) => r.status?.endsWith('_confirmed');
const category = (r) => (symbols[r.kind] ? r.kind : 'modified');
function nameOf(r) {
  if (isTest()) {
    if (r.kind === 'diagnostic') return r.path;
    try {
      const id = JSON.parse(r.path);
      if (id.length === 1 && typeof id[0] === 'string') return id[0];
      if (id.length === 1 && typeof id[0] === 'number') return r.path.slice(1, -1);
    } catch {}
    return r.path;
  }
  if (r.row !== undefined) {
    const id = r.row.startsWith('"') ? JSON.parse(r.row) : r.row;
    return id + (r.path ? ' · ' + displayPath(r.path) : '');
  }
  return displayPath(r.path);
}
const activeRows = () => rows.filter((r) => !r.ignored);
function matches(r) {
  if (filter === 'risk' && (!r.risk || r.ignored)) return false;
  if (filter === 'kept' && (r.ignored || accepted(r))) return false;
  if (filter === 'ignored' && !r.ignored) return false;
  if (filter === 'open' && resolved(r)) return false;
  if (hues[filter] && (category(r) !== filter || r.ignored)) return false;
  return (
    !search ||
    [r.name, r.path, r.before, r.after, r.message, r.location].some((t) =>
      t?.toLowerCase().includes(search.toLowerCase()),
    )
  );
}
async function loadData(next, { retain = false, focusId, review = false } = {}) {
  const ticket = ++request;
  const r = await invoke(next);
  if (ticket !== request) return false;
  const previous = q;
  q = next;
  result = r;
  indices = isTest() ? null : [indexText(r.left), indexText(r.right)];
  rows = r.rows;
  for (const [i, item] of rows.entries()) {
    item.i = i;
    item.name = nameOf(item);
    item.line =
      (item.before === undefined
        ? indices?.[1].index.get(item.newPath)?.start
        : indices?.[0].index.get(item.oldPath)?.start) ?? i;
  }
  const priority = (item) =>
    item.ignored
      ? 5
      : resolved(item)
        ? 4
        : item.kind === 'diagnostic'
          ? 0
          : item.risk
            ? 1
            : item.kind === 'added'
              ? 3
              : 2;
  order = rows.slice().sort((a, b) => priority(a) - priority(b) || a.line - b.line || a.i - b.i);
  if (!retain) {
    keep.clear();
    filter = 'all';
    search = '';
    searching = false;
  }
  if (!review) previousReview = undefined;
  else previousReview = previous;
  if (q.sample && !checkpoints.has(q)) checkpoints.set(q, new Set());
  selected = order.find((x) => x.path === focusId)?.i ?? order[0]?.i;
  tab = 'detail';
  reverse = false;
  revision++;
  renderPage();
  return true;
}
// The empty JSON Pointer is legitimate. For whole rows copy the primary key,
// and for the document itself use its nonempty URI fragment representation.
function copyTarget(r) {
  if (isTest()) return { label: '复制 ID', value: r.path };
  if (r.path) return { label: '复制路径', value: r.path };
  if (r.row !== undefined) return { label: '复制主键', value: r.name };
  return { label: '复制根节点引用（#）', value: '#' };
}
function renderPage() {
  $('modeTitle').textContent = modes[q.mode][1];
  $('title').textContent = q.title;
  $('title').title = q.title;
  $('sample').hidden = !q.sample;
  document.title = q.title + ' · MoonPortSync';
  $('tools').innerHTML =
    '<div class="navtitle">工具箱</div>' +
    Object.entries(modes)
      .map(
        ([key, [ic, name]]) =>
          `<button class="${key === q.mode ? 'current' : ''}" data-act="tool" data-value="${key}">${icon(ic)}${name}</button>`,
      )
      .join('') +
    `<button data-act="try-patch">${icon('patch')}补丁试跑</button>`;
  $('examples').innerHTML =
    '<div class="navtitle">示例项目</div>' +
    Object.entries(samples)
      .map(
        ([key, [ic, name, color]]) =>
          `<button data-act="example" class="${q.sample === key ? 'on' : ''}" data-value="${key}"><span style="color:${color}">${icon(ic)}</span>${name}</button>`,
      )
      .join('');
  $('rules').innerHTML =
    icon('gear') +
    (isTest() ? '提取与清单' : '对比规则') +
    (isTest() || (!q.ignore.length && !q.key)
      ? ''
      : `<span>${q.ignore.length + Number(!!q.key)}</span>`);
  $('sources').innerHTML =
    ['left', 'right']
      .map((side, i) => {
        const name = i ? q.rn : q.ln,
          fmt = i ? q.rf : q.lf;
        return `<button class="source ${i ? 'new' : 'old'}" data-act="edit" data-side="${side}" title="${esc(name)} · 点击编辑或拖入文件">
      <span class="file">${icon(q.mode === 'table' ? 'table' : 'code')}</span>
      <span class="truncate"><strong>${esc(name)}</strong><span class="meta"><b>${i ? '新版' : '旧版'}</b><em></em>${fmt.toUpperCase()}<em></em><span class="size">${size(q[side])}</span></span></span>
      <span class="edit">${icon('edit')}<small>编辑</small></span>
    </button>`;
      })
      .join('') +
    (isTest()
      ? ''
      : '<button class="icon" id="swap" data-act="swap" title="交换新旧版本" aria-label="交换新旧版本">' +
        icon('swap') +
        '</button>');
  renderSummary();
  renderList(true);
  renderFocus();
}
function renderSummary() {
  const active = activeRows(),
    isFiltered = filter !== 'all';
  const legend = Object.keys(hues).map((kind) => [
    kind,
    active.filter((r) => category(r) === kind).length,
  ]);
  if (isTest() && active.some((r) => r.kind === 'diagnostic'))
    legend.push(['diagnostic', active.filter((r) => r.kind === 'diagnostic').length]);
  const statistics = legend.filter(([k, n]) => !isTest() || n);
  const color = (k) => hues[k] || '#f2a644';
  $('summary').innerHTML = `<div class="row">
    ${searching ? `<input type="search" id="query" aria-label="搜索路径或值" placeholder="搜索路径或值" value="${esc(search)}">${ib('close', 'search', '收起搜索')}` : `<h2>${isTest() ? '复核项' : '变更列表'}</h2><span class="count">${active.length}</span><div class="grow"></div>${ib('search', 'search', '搜索 (/)')}`}
    <button class="icon small ${isFiltered ? 'active' : ''}" title="筛选" aria-label="筛选" data-act="filter">${icon('filter')}</button></div>
    <div class="strip">${statistics
      .filter(([, n]) => n)
      .map(([k, n]) => `<div style="background:${color(k)};flex:${n}"></div>`)
      .join('')}</div>
    <div class="legend">${statistics.map(([k, n]) => `<button class="${filter === k ? 'active' : ''}" data-act="choose-filter" data-value="${k}" ${!n ? 'disabled' : ''}><i style="background:${color(k)}"></i>${isTest() && k === 'modified' ? '调整' : labels[k]} <b>${n}</b></button>`).join('')}
    ${!statistics.length ? '没有待处理项' : ''}</div>`;
}
let visible = [],
  limit = 150;
function renderList(reset = false) {
  syncUnloadWarning();
  visible = order.filter(matches);
  if (reset) limit = 150;
  const pos = visible.findIndex((r) => r.i === selected);
  if (pos < 0) selected = visible[0]?.i;
  else if (pos >= limit) limit = pos + 100;
  const list = $('list'),
    oldTop = reset ? 0 : list.scrollTop;
  let ignored = false;
  list.innerHTML =
    visible
      .slice(0, limit)
      .map((r) => {
        let section = '';
        if (!ignored && r.ignored) {
          ignored = true;
          section = `<div class="divider">已忽略 · ${rows.length - activeRows().length}</div>`;
        }
        const k = category(r),
          mark = r.ignored
            ? 'eyeoff'
            : isTest()
              ? resolved(r)
                ? 'done'
                : null
              : !accepted(r)
                ? 'undo'
                : null;
        return (
          section +
          `<button class="item ${selected === r.i ? 'selected' : ''} ${r.ignored ? 'off' : ''}" data-act="select" data-value="${r.i}" aria-pressed="${selected === r.i}" title="${esc(r.name)}">
      <span class="changeicon ${k}">${icon(symbols[k])}</span>
      <span class="name"><bdi>${esc(r.name)}</bdi></span>
      ${r.risk && !r.ignored && !mark ? '<span class="flag" title="需要关注">' + icon('warn') + '</span>' : ''}
      <span class="kind">${mark ? icon(mark) : labels[r.kind]}</span>
    </button>`
        );
      })
      .join('') +
    (visible.length > limit ? '<button class="flat" data-act="more">显示更多 ↓</button>' : '');
  if (!visible.length)
    list.innerHTML = `<div class="empty">${rows.length ? '此筛选下没有结果<button data-act="clear-filter">重置筛选</button>' : '未发现变更'}</div>`;
  list.scrollTop = oldTop;
  const active = activeRows();
  const count = isTest() ? active.filter(resolved).length : active.filter(accepted).length;
  $('tally').innerHTML =
    `${icon(isTest() ? 'done' : 'merge')}${isTest() ? '已确认' : '已采用'} <b>${count}</b> / ${active.length} 项<div class="grow"></div>${isTest() ? '<button class="flat" data-act="save-mapping">导出清单</button>' : `<button class="flat" data-act="batch">批量选择${icon('down')}</button>`}`;
}
function renderTabs() {
  const countingIgnored = rows[selected]?.ignored;
  const counted = visible.filter((r) => !!r.ignored === !!countingIgnored);
  const at = counted.findIndex((r) => r.i === selected);
  const tabs = isTest()
    ? [
        ['detail', 'split', '用例详情'],
        ['mapping', 'list', '本地清单'],
        ['markdown', 'file', '报告'],
      ]
    : [
        ['detail', 'split', '差异详情'],
        ['merged', 'merge', '合并预览'],
        ['patch', 'patch', 'JSON Patch'],
      ];
  $('tabs').innerHTML =
    tabs
      .map(
        ([k, i, name]) =>
          `<button class="tab ${tab === k ? 'chosen' : ''}" data-act="tab" data-value="${k}">${icon(i)}${name}</button>`,
      )
      .join('') +
    (tab === 'detail' && at >= 0
      ? `<div class="tab-actions"><span>${countingIgnored ? '已忽略 ' : ''}${at + 1} / ${counted.length}</span>${ib('left', 'prev', '上一项 (K)', visible[0].i !== selected ? '' : 'disabled')}${ib('right', 'next', '下一项 (J)', visible.at(-1).i !== selected ? '' : 'disabled')}</div>`
      : '');
}
function codePane(r, n) {
  const raw = n ? r.after : r.before,
    side = n ? '新版' : '旧版',
    path = n ? r.newPath : r.oldPath;
  let body = '';
  if (raw === undefined) {
    body = `<div class="empty">${side}无此项</div>`;
  } else {
    let lines, start, end, a, b;
    if (isTest()) {
      lines = raw.split('\n');
      start = 0;
      end = lines.length - 1;
      a = 0;
      b = end;
    } else {
      const idx = indices[n],
        entry = idx.index.get(path);
      if (!entry) {
        lines = [raw];
        start = end = a = b = 0;
      } else {
        lines = idx.lines;
        start = entry.start;
        end = entry.end;
        const context = innerHeight > 810 && innerWidth > 860 ? 4 : 3;
        a = Math.max(0, start - context);
        b = Math.min(lines.length - 1, Math.max(a + context * 2, end + context));
      }
    }
    const other = isTest() ? ((n ? r.before : r.after) || '').split('\n') : [];
    for (let j = a; j <= Math.min(b, a + 180); j++) {
      const hot = isTest() ? lines[j] !== other[j] : j >= start && j <= end;
      const excerpt = lines[j].length > 1500 ? lines[j].slice(0, 1500) + '…' : lines[j];
      body += `<div class="line ${hot ? 'hl' : ''}"><span class="ln">${j + 1}</span><span class="sign">${hot ? (n ? '+' : '−') : ''}</span><span class="src">${highlight(excerpt)}</span></div>`;
    }
    if (b > a + 180 || lines.slice(a, Math.min(b + 1, a + 181)).some((line) => line.length > 1500))
      body += '<p class="muted">已截断预览，复制可取完整值</p>';
  }
  return `<div class="pane ${n ? 'new' : 'old'}"><div class="pane-title"><span></span>${side}<code class="truncate">${esc(isTest() ? (n ? r.afterLocation : r.beforeLocation) : typeOf(raw))}</code><div class="grow"></div>${raw === undefined ? '' : ib('copy', n ? 'copy-new' : 'copy-old', '复制' + side + '值')}</div><div class="lines">${body}</div></div>`;
}
function describe(r) {
  if (isTest()) {
    const extra = [
      r.location && '测试位置 ' + r.location,
      r.localExpected !== undefined && '本地预期 ' + r.localExpected,
      r.reason && '原跳过理由 ' + r.reason,
    ]
      .filter(Boolean)
      .join(' · ');
    return (statuses[r.status] || '请核对本地测试。') + (extra ? ' ' + extra : '');
  }
  if (r.ignored) return '此项命中忽略规则。合并结果保留旧版，补丁不会包含这项改动。';
  if (r.kind === 'type') {
    const a = typeOf(r.before),
      b = typeOf(r.after);
    return (
      `字段类型从 ${a} 变为 ${b}，` +
      (a === 'number' && b === 'string'
        ? '直接相加可能变成字符串拼接。'
        : a === 'boolean'
          ? '原先的布尔判断可能失效。'
          : '请检查依赖原类型的读取和校验逻辑。')
    );
  }
  if (r.kind === 'removed')
    return r.row && !r.path
      ? '新版不含这条记录。请核对主键是否变化，再决定是否删除整行。'
      : '新版缺少此项。依赖它的代码可能需要提供默认值或更新读取逻辑。';
  if (r.kind === 'added')
    return r.row && !r.path
      ? '新版新增记录，采用后会追加到已有记录末尾。'
      : '新版新增此项。若使用严格的字段校验，请同步核对允许的字段。';
  if (q.mode === 'table') return '已按主键 ' + q.key + ' 对齐。表格中的空单元格与缺失列分开处理。';
  return '值已变化，类型保持不变。可以保留这一项的旧值，再预览合并结果。';
}
function renderFocus() {
  const token = ++revision;
  renderTabs();
  if (tab !== 'detail') {
    renderOutput(token).catch((e) => {
      if (token !== revision) return;
      $('focus').innerHTML =
        `<div class="empty" role="alert">${icon('warn')}<h3>未能生成预览</h3><p>${esc(e.message)}</p><button data-act="tab" data-value="${tab}">重试预览</button></div>`;
    });
    return;
  }
  const r = rows[selected],
    focus = $('focus');
  if (!r) {
    focus.innerHTML = `<div class="empty">${icon(rows.length ? 'search' : 'done')}<h3>${rows.length ? '没有匹配的变更' : '两版没有可见差异'}</h3>${rows.length ? '重置筛选或尝试其他关键词。' : isTest() ? '用例未变化，工具不会运行本地测试。' : q.key ? '主键对齐后内容相同，行序差异不计入变更。' : '对象字段顺序、缩进和等值数字写法不影响比较。'}<button data-act="${rows.length ? 'clear-filter' : 'edit'}">${rows.length ? '重置筛选' : '编辑数据'}</button></div>`;
    return;
  }
  if (r.kind === 'diagnostic') {
    focus.innerHTML = `<div class="detail"><div class="head"><span class="tag warn">诊断</span><div class="path">${esc(r.path)}</div></div><div class="hint warn">${icon('warn')}${esc(r.message)}</div><pre class="output mono">${esc(r.locations.join('\n'))}</pre></div><div class="foot"><button data-act="edit">编辑数据与配置</button></div>`;
    return;
  }
  const k = category(r),
    risk = r.risk && !r.ignored;
  focus.innerHTML = `<div class="detail">
    <div class="head"><div class="path">${esc(r.name)}</div>${ib('copy', 'path', copyTarget(r).label)}
    <div class="grow"></div><span class="tag ${k}">${r.ignored ? '已忽略' : r.kind === 'type' ? '类型变化' : labels[r.kind] + (isTest() && k === 'modified' ? '变化' : '')}</span></div>
    <div class="hint ${risk ? 'warn' : ''}">${icon(risk ? 'warn' : r.ignored ? 'eyeoff' : resolved(r) ? 'done' : 'dot')}<span>${risk ? '<b>风险提示　</b>' : ''}${esc(describe(r))}</span></div>
    ${(q.mode === 'table' && tableView(r)) || `<div class="diff">${codePane(r, 0)}${codePane(r, 1)}</div>`}
  </div><div class="foot">${footer(r)}</div>`;
}
function footer(r) {
  if (isTest()) {
    return `<span class="muted">${esc(result.version)} · ${result.unchanged} 条未变</span><div class="grow"></div>${previousReview ? '<button class="flat" data-act="undo-review">撤销登记</button>' : ''}<button class="primary" data-act="review" ${['mapping_ambiguous', 'pairing_uncertain'].includes(r.status) ? 'disabled' : ''}>${icon('done')}登记复核</button>`;
  }
  if (r.ignored)
    return '<span class="muted">此路径已忽略</span><div class="grow"></div><button data-act="rules">调整忽略规则</button>';
  const canIgnore = r.path && !parts(r.path).includes('*') && !/[\n\r]/.test(r.path);
  const option = (take, label) =>
    `<button class="toggle ${take === accepted(r) ? 'active' : ''}" aria-pressed="${take === accepted(r)}" data-act="${take ? 'take' : 'keep'}">${take === accepted(r) ? icon('check') : ''}${label}</button>`;
  return `${canIgnore ? `<button class="flat" data-act="ignore">${icon('eyeoff')}${q.key ? '忽略此列' : '忽略路径'}</button>` : ''}<div class="grow"></div>${option(false, '保留旧版')}${option(true, '采用新版')}`;
}
