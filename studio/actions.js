const files = {
  json: 'report.json',
  markdown: 'report.md',
  patch: 'forward.patch.json',
  undo: 'rollback.patch.json',
  merged: 'merged.json',
  csv: 'merged.csv',
  mapping: 'local.json',
  template: 'pending.json',
};
async function artifact(kind) {
  if (kind === 'mapping') return q.mapping;
  return invoke(q, kind, { keep: [...keep] });
}
async function renderOutput(token) {
  const kind = tab === 'patch' && reverse ? 'undo' : tab;
  const el = $('focus');
  el.innerHTML = '<div class="empty">生成预览…</div>';
  const text = await artifact(kind);
  if (token !== revision) return;
  preview = text;
  const chosen = activeRows().filter(accepted).length;
  const description = {
    merged:
      '已采用 ' +
      chosen +
      ' 项变更。未采用和忽略的项目保留旧值。' +
      (q.key ? ' 以旧版行序为准，新增行追加在末尾。' : ''),
    patch: '从旧版生成当前合并结果。',
    undo: '只应用到本次合并结果，恢复旧版数据。',
    mapping: '当前清单仅保存在页面中。登记复核后请下载保存。',
    markdown: '对比两版测试数据和维护者记录，未执行本地测试。',
  }[kind];
  const cutoff = text.length > 220000;
  const excerpt = cutoff ? text.slice(0, 220000) + '\n…（预览截断，下载或复制可获取全文）' : text;
  el.innerHTML = `<div class="detail">
    ${tab === 'patch' ? `<div class="modes"><button class="${reverse ? '' : 'chosen'}" data-act="forward">正向补丁</button><button class="${reverse ? 'chosen' : ''}" data-act="reverse">回退补丁</button></div>` : ''}
    <div class="muted">${description}${q.key && tab === 'patch' ? ' 表格补丁以解析后的 JSON 数组为基准。' : ''}</div>
    <pre class="output mono">${kind === 'markdown' ? esc(excerpt) : highlight(excerpt)}</pre>
    </div><div class="foot">${tab === 'patch' ? '<button data-act="try-patch">试跑补丁</button>' : `<span class="muted">${size(text)}</span>`}<div class="grow"></div>
    <button class="flat" data-act="copy-preview">${icon('copy')}复制</button><button class="primary" data-act="save" data-value="${kind}">${icon('download')}下载${kind === 'merged' ? ' JSON' : tab === 'patch' ? '补丁' : ''}</button></div>`;
}
function menu(anchor, items) {
  const box = $('menu');
  box.innerHTML = items
    .map((item) => {
      if (!item) return '<hr>';
      const [ic, text, act, value = '', hint = '', checked = false] = item;
      return `<button class="${checked ? 'selected' : ''}" data-act="${act}" data-value="${value}">${icon(ic)}${text}<small>${hint}</small></button>`;
    })
    .join('');
  const rect = anchor.getBoundingClientRect();
  box.hidden = false;
  box.style.left =
    Math.max(6, Math.min(innerWidth - box.offsetWidth - 6, rect.right - box.offsetWidth)) + 'px';
  box.style.top =
    (rect.bottom + box.offsetHeight + 12 > innerHeight
      ? Math.max(5, rect.top - box.offsetHeight - 6)
      : rect.bottom + 6) + 'px';
  if (document.body.classList.contains('keyboard')) box.querySelector('button')?.focus();
}
function choose(i, scroll = false) {
  selected = i;
  tab = 'detail';
  renderList();
  renderFocus();
  const el = $('list').querySelector('.selected');
  if (el) {
    const list = $('list'),
      a = list.getBoundingClientRect(),
      b = el.getBoundingClientRect();
    if (b.top < a.top) list.scrollTop += b.top - a.top - 4;
    else if (b.bottom > a.bottom) list.scrollTop += b.bottom - a.bottom + 4;
  }
  if (scroll && innerWidth <= 860) $('tabs').scrollIntoView({ block: 'start' });
}
function next(delta) {
  const row = visible[visible.findIndex((x) => x.i === selected) + delta];
  if (row) choose(row.i);
}
const hideNav = () => document.body.classList.remove('show-nav');
let pendingExample;
async function act(el) {
  const { act: a, value: v, side } = el.dataset;
  const r = rows[selected],
    dialog = $('dialog');
  const reset = () => {
    filter = 'all';
    search = '';
    searching = false;
    renderSummary();
    renderList(true);
    renderFocus();
  };
  switch (a) {
    case 'sidebar':
      document.body.classList.toggle(innerWidth <= 1050 ? 'show-nav' : 'collapsed');
      return;
    case 'theme': {
      const dark = document.documentElement.toggleAttribute('data-dark');
      $('theme').innerHTML = icon(dark ? 'sun' : 'moon');
      return;
    }
    case 'help':
    case 'about':
      hideNav();
      help(a === 'about');
      return;
    case 'close':
      if (dialogType === 'edit' || dialogType === 'rules') request++;
      dialog.close();
      return;
    case 'example':
      hideNav();
      if (unsaved()) {
        pendingExample = v;
        openModal(
          '打开示例项目',
          '<p>打开示例会替换当前工作区。若需要保留修改，请先取消并导出。</p>',
          submit('switch', '打开示例'),
        );
        return;
      }
      await loadData(example(v));
      return;
    case 'switch':
      dialog.close();
      await loadData(example(pendingExample));
      return;
    case 'tool':
    case 'new':
      hideNav();
      editor(blank(v || q.mode), 'left');
      return;
    case 'edit':
      editor(q, side);
      return;
    case 'rules':
      rules();
      return;
    case 'try-patch':
      hideNav();
      await patchDialog();
      return;
    case 'apply':
      await applyPatch();
      return;
    case 'save-applied':
      save($('patch-output').value, 'applied.json');
      return;
    case 'patch-edit':
      patchForm(patchDraft);
      return;
    case 'mode': {
      readDraft();
      if (draft.mode === v) return;
      const next = { ...draft, mode: v, key: v === 'table' ? '/id' : '', sample: '' };
      delete next.tableDrop;
      if (!draft.left && !draft.right) Object.assign(next, blank(v), { title: draft.title });
      if (v === 'test') {
        next.lf = 'json';
        next.rf = 'json';
        next.ignore = [];
      }
      if (v === 'table' && draft.mode === 'json') next.ignore = [];
      const edited = draftEdited;
      editor(next);
      draftEdited = edited;
      syncUnloadWarning();
      return;
    }
    case 'pick':
      pick(v);
      return;
    case 'clear':
      $(v).value = '';
      $(v).focus();
      markDraftEdited();
      updateColumns();
      return;
    case 'pretty': {
      const original = $(v).value;
      const text = await invoke({ ...blank('json'), left: original }, 'pretty');
      if ($(v)?.value === original) $(v).value = text;
      return;
    }
    case 'run':
      await runDraft();
      return;
    case 'swap':
      if (keep.size) {
        openModal(
          '交换新旧版本',
          `<p>交换后会重新比较，清除当前 ${keep.size} 项「保留旧版」选择。原始文件不会改动。</p>`,
          submit('confirm-swap', '交换并重置选择'),
        );
        return;
      }
      await swapInputs();
      return;
    case 'confirm-swap':
      dialog.close();
      await swapInputs();
      return;
    case 'select':
      choose(Number(v), true);
      return;
    case 'column':
      if (!visible.some((x) => x.i === Number(v))) reset();
      choose(Number(v));
      return;
    case 'more':
      limit += 150;
      renderList();
      return;
    case 'prev':
      next(-1);
      return;
    case 'next':
      next(1);
      return;
    case 'tab':
      tab = v;
      renderFocus();
      return;
    case 'reverse':
    case 'forward':
      reverse = a === 'reverse';
      renderFocus();
      return;
    case 'filter': {
      const options = isTest()
        ? [
            ['all', '全部复核项'],
            ['risk', '风险与诊断'],
            ['open', '尚未确认'],
          ]
        : [
            ['all', '全部变更'],
            ['risk', '只看风险'],
            ['kept', '保留旧版'],
            ['ignored', '已忽略'],
          ];
      menu(
        el,
        options.map(([k, t]) => [
          k === filter ? 'check' : 'list',
          t,
          'choose-filter',
          k,
          '',
          filter === k,
        ]),
      );
      return;
    }
    case 'choose-filter':
      filter = filter === v ? 'all' : v;
      tab = 'detail';
      renderSummary();
      renderList(true);
      renderFocus();
      return;
    case 'clear-filter':
      reset();
      return;
    case 'search':
      searching = !searching;
      search = '';
      renderSummary();
      renderList(true);
      renderFocus();
      $('query')?.focus();
      return;
    case 'batch':
      menu(el, [
        ['check', '全部采用新版', 'bulk', 'all'],
        ['shield', '仅采用非风险项', 'bulk', 'safe'],
        ['undo', '全部保留旧版', 'bulk', 'none'],
      ]);
      return;
    case 'bulk':
      keep = new Set(
        activeRows()
          .filter((row) => v === 'none' || (v === 'safe' && row.risk))
          .map((row) => row.i),
      );
      renderList();
      renderFocus();
      notice('已更新全部变更的合并选择');
      return;
    case 'keep':
    case 'take':
      if (a === 'keep') keep.add(selected);
      else keep.delete(selected);
      renderList();
      renderFocus();
      return;
    case 'ignore':
      await loadData({ ...q, ignore: [...q.ignore, r.path], sample: '' }, { retain: true });
      notice('已忽略 ' + r.path + '，可在对比规则中恢复');
      return;
    case 'path':
      await copy(copyTarget(r).value);
      return;
    case 'copy-old':
      await copy(r.before);
      return;
    case 'copy-new':
      await copy(r.after);
      return;
    case 'copy-preview':
      await copy(preview);
      return;
    case 'export': {
      const docs = [
        ['file', 'Markdown 报告', 'save', 'markdown', '.md'],
        ['code', '结构化报告', 'save', 'json', '.json'],
      ];
      const outputs = isTest()
        ? [
            ['list', '当前本地清单', 'save', 'mapping'],
            ['plus', '待核对清单模板', 'save', 'template'],
            ['gear', '提取配置', 'config'],
          ]
        : [
            ['merge', '合并结果', 'save', 'merged', '.json'],
            ['patch', '正向补丁', 'save', 'patch', '.json'],
            ['undo', '回退补丁', 'save', 'undo', '.json'],
          ];
      if (q.mode === 'table') outputs.splice(1, 0, ['table', '合并表格', 'save', 'csv', '.csv']);
      menu(el, [['box', '保存工作台副本', 'snapshot', '', '.html'], null, ...docs, null, ...outputs]);
      return;
    }
    case 'snapshot':
      openModal(
        '保存可继续编辑的工作台',
        `<p>生成一份独立 HTML 文件。双击即可恢复两版数据、对比规则和当前${isTest() ? '复核记录' : '合并选择'}，无需安装软件。</p><div class="hint warn">${icon('warn')}副本包含完整原始数据，包括已忽略的值。文件未加密，请在转交前检查内容。</div>`,
        submit('save-project', '保存完整副本'),
      );
      return;
    case 'save-project': {
      const payload = JSON.stringify({ q: { ...q, sample: '' }, keep: [...keep] }).replaceAll(
        '<',
        '\\u003c',
      );
      const html = shell.replace(
        '</head>',
        () => `<script type="application/json" id="saved-project">${payload}<\/script></head>`,
      );
      dialog.close();
      save(html, 'MoonPortSync-workspace.html');
      markSaved();
      return;
    }
    case 'config':
      save(q.config, 'config.json');
      return;
    case 'save-mapping':
      save(q.mapping, files.mapping);
      return;
    case 'save':
      save(await artifact(v), files[v]);
      if (v === 'csv') notice('已导出 CSV。可能被解析为公式的文本已加单引号前缀。');
      return;
    case 'review':
      reviewDialog();
      return;
    case 'record': {
      if (!$('confirmed').checked) throw new Error('请先确认你已完成核对');
      const mapping = await invoke(q, 'review', {
        status: $('decision')?.value || 'removed',
        detail: $('evidence')?.value || '',
        id: r.path,
      });
      await loadData({ ...q, mapping, sample: '' }, { focusId: r.path, review: true });
      dialog.close();
      notice('已更新当前清单，请导出保存');
      return;
    }
    case 'undo-review':
      if (previousReview) await loadData(previousReview, { focusId: r.path });
      return;
  }
}
document.addEventListener('click', (event) => {
  const button = event.target.closest('button[data-act]'),
    box = $('menu');
  const wasOpen = !box.hidden;
  box.hidden = true;
  if (!button) return;
  if (wasOpen && button === box._trigger) return;
  act(button).catch(error);
  if (!box.hidden) box._trigger = button;
});
async function swapInputs() {
  await loadData({
    ...q,
    left: q.right,
    right: q.left,
    lf: q.rf,
    rf: q.lf,
    ln: q.rn,
    rn: q.ln,
    sample: '',
  });
}
function markDraftEdited() {
  draftEdited = true;
  syncUnloadWarning();
}
let columnsTimer;
document.addEventListener('input', (e) => {
  if (e.target.closest('dialog')) markDraftEdited();
  if ($('rowKey') && ['left', 'right'].includes(e.target.id)) {
    clearTimeout(columnsTimer);
    columnsTimer = setTimeout(updateColumns, 300);
  }
  if (e.target.id === 'query') {
    search = e.target.value.trim();
    tab = 'detail';
    renderList(true);
    renderFocus();
  }
});
document.addEventListener('change', (e) => {
  const id = e.target.id;
  if (id === 'leftFmt' || id === 'rightFmt') {
    updateColumns();
    showTableHint();
    const key = id.slice(0, -3);
    document.querySelector(`[data-act=pretty][data-value=${key}]`).hidden = e.target.value !== 'json';
  } else if (id === 'columns' && e.target.value) {
    $('rowKey').value = e.target.value;
  } else if (id === 'decision') {
    const skip = e.target.value === 'skipped';
    $('evidence').value = (skip ? rows[selected].reason : rows[selected].location) || '';
    $('evidence').placeholder = skip ? '请填写本次跳过的原因' : 'tests/date_test.mbt:4';
    $('detailLabel').textContent = skip ? '跳过理由' : '测试位置';
    $('confirmed').checked = false;
  }
});
document.addEventListener('pointerdown', () => document.body.classList.remove('keyboard'));
document.addEventListener('keydown', (e) => {
  document.body.classList.add('keyboard');
  if (e.ctrlKey || e.metaKey || e.altKey || e.isComposing || $('dialog').open) return;
  if (e.key === 'Escape') {
    if (!$('menu').hidden) {
      $('menu').hidden = true;
      return;
    }
    hideNav();
    if (searching) document.querySelector('[data-act=search]').click();
    return;
  }
  if (e.target.matches('textarea,input,select')) return;
  if (e.key === '/') {
    e.preventDefault();
    if (!searching) document.querySelector('[data-act=search]').click();
    $('query')?.focus();
  }
  if (e.key === '?') help();
  if (e.key === 'j') next(1);
  if (e.key === 'k') next(-1);
});
window.addEventListener('resize', () => {
  $('menu').hidden = true;
  if (innerWidth > 1050) hideNav();
});
window.addEventListener('scroll', () => {
  $('menu').hidden = true;
});
$('dialog').addEventListener('cancel', () => {
  request++;
});
$('dialog').addEventListener('close', () => {
  if (!$('dialog').open) {
    draft = null;
    draftEdited = false;
    syncUnloadWarning();
  }
});
let dragZone, leaveFrame;
function clearDrag() {
  dragZone?.classList.remove('drag');
  dragZone = null;
}
for (const type of ['dragenter', 'dragover', 'dragleave', 'drop']) {
  document.addEventListener(type, (e) => {
    if (!e.dataTransfer?.types.includes('Files')) return;
    e.preventDefault();
    const target = e.target.closest('[data-side]');
    if (type === 'dragleave') {
      if (target === dragZone && !target?.contains(e.relatedTarget))
        leaveFrame = requestAnimationFrame(clearDrag);
      return;
    }
    cancelAnimationFrame(leaveFrame);
    if (type === 'drop') {
      clearDrag();
      if (target) setFile(target.dataset.side, e.dataTransfer.files[0]).catch(error);
    } else if (target !== dragZone) {
      clearDrag();
      dragZone = target;
      target?.classList.add('drag');
    }
  });
}
async function start() {
  if (savedProject) {
    try {
      const saved = JSON.parse(savedProject);
      await loadData(saved.q);
      keep = new Set(saved.keep.filter((i) => Number.isInteger(i) && i >= 0 && i < rows.length));
      markSaved();
      renderList();
      renderFocus();
      return;
    } catch (e) {
      notice('无法恢复工作台副本，已打开示例。' + e.message, true);
    }
  }
  await loadData(example('order'));
}
function startupError(e) {
  $('sources').innerHTML = '';
  $('focus').innerHTML =
    `<div class="empty" role="alert">${icon('warn')}<h3>工作台未启动</h3><p>${esc(e.message)}</p><button id="retry">重新启动</button></div>`;
  $('retry').onclick = () => start().catch(startupError);
}
start().catch(startupError);
