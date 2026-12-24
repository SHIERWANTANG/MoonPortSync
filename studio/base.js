'use strict';
const $ = (id) => document.getElementById(id);
// Capture the clean app once, before rendering any values. Never copy a
// previously embedded project, dialog draft or live DOM into another export.
const savedProject = $('saved-project')?.textContent;
$('saved-project')?.remove();
const shell = '<!doctype html>\n' + document.documentElement.outerHTML;
const assets = JSON.parse($('assets').textContent);
const icons = {
  plus: 'M12 5v14M5 12h14',
  minus: 'M5 12h14',
  close: 'm6 6 12 12M18 6 6 18',
  panel: 'M4 4h16a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1M9 4v16',
  code: 'M9 3H7q-2 0-2 2v5l-2 2 2 2v5q0 2 2 2h2M15 3h2q2 0 2 2v5l2 2-2 2v5q0 2-2 2h-2',
  table: 'M4 4h16q1 0 1 1v14q0 1-1 1H4q-1 0-1-1V5q0-1 1-1M3 9h18M3 14h18M10 9v11',
  test: 'M8 3h8M10 3v6L4 19q-.8 2 1.5 2h13q2.3 0 1.5-2L14 9V3M8 13h8',
  file: 'M6 2h8l5 5v13q0 2-2 2H6q-2 0-2-2V4q0-2 2-2M14 2v6h5M8 13h7M8 17h5',
  gear: 'M4 6h9m4 0h3M4 12h3m4 0h9M4 18h8m4 0h4M13 4v4M7 10v4M12 16v4',
  order: 'M5 3h14v18l-3.5-2-3.5 2-3.5-2L5 21ZM9 8h6M9 12h4',
  box: 'M12 2 3 7v10l9 5 9-5V7ZM3 7l9 5 9-5m-9 5v10M7.5 4.5l9 5',
  calendar:
    'M5 5h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V7q0-2 2-2M7 3v4m10-4v4M3 10h18M8 14h1m3 0h1m3 0h1M8 17h1m3 0h1',
  shield: 'M12 2c2 2 5 3 8 3v7c0 5-4 8-8 10-4-2-8-5-8-10V5q5-.5 8-3Zm-3.5 10 2.5 2.5 5-5',
  help: 'M22 12A10 10 0 1 1 2 12a10 10 0 0 1 20 0ZM9 9a3 3 0 1 1 4.5 2.6Q12 12.5 12 14m0 3v.1',
  moon: 'M20.7 14A9 9 0 0 1 10 3.3 9 9 0 1 0 20.7 14Z',
  sun: 'M17 12a5 5 0 1 1-10 0 5 5 0 0 1 10 0ZM12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1',
  right: 'm9 6 6 6-6 6',
  left: 'm15 6-6 6 6 6',
  down: 'm6 9 6 6 6-6',
  arrow: 'M4 12h16m-6-6 6 6-6 6',
  download: 'M12 3v12m-5-5 5 5 5-5M4 16v3q0 2 2 2h12q2 0 2-2v-3',
  upload: 'M12 16V3m-5 5 5-5 5 5M4 16v3q0 2 2 2h12q2 0 2-2v-3',
  edit: 'M15 5l4 4M4 20l4.5-1L21 6.5a1 1 0 0 0 0-1.5l-2-2a1 1 0 0 0-1.5 0L5 15.5Z',
  swap: 'M3 8h17l-4-4M21 16H4l4 4',
  search: 'M18 10.5A7.5 7.5 0 1 1 3 10.5a7.5 7.5 0 0 1 15 0ZM16 16l5 5',
  filter: 'M3 5h18l-7 8v6l-4 2v-8Z',
  warn: 'M10.4 4a1.9 1.9 0 0 1 3.2 0l8 14a1.7 1.7 0 0 1-1.6 2.6H4A1.7 1.7 0 0 1 2.4 18ZM12 9v4m0 4v.1',
  check: 'm5 12 4 4L19 6',
  done: 'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0Zm-15 0 3.5 3.5 6-7',
  copy: 'M10 8h9q2 0 2 2v9q0 2-2 2h-9q-2 0-2-2v-9q0-2 2-2ZM4 16q-1 0-1-2V5q0-2 2-2h9q2 0 2 1',
  split: 'M4 4h16q1 0 1 1v14q0 1-1 1H4q-1 0-1-1V5q0-1 1-1ZM12 4v16M5.5 12h4m5 0h4m-2-2v4',
  merge: 'M6 3v12a5 5 0 0 0 5 5h7m-3-3 3 3-3 3M18 3v5a5 5 0 0 1-5 5H6M3 3h6m6 0h6',
  patch: 'm7 7-5 5 5 5m10-10 5 5-5 5M14 4l-4 16',
  eyeoff:
    'm3 3 18 18M9 5.6A10 10 0 0 1 12 5q6.5 0 10 7l-3 4M6 7 2 12q4 7 10 7a10 10 0 0 0 5-1.3M9.7 10a3 3 0 0 0 4 4.2',
  undo: 'M9 5 3 11l6 6M4 11h10q7 0 7 8',
  type: 'M4 7V4h16v3m-8-3v16m-4 0h8',
  dot: 'M16 12a4 4 0 1 1-8 0 4 4 0 1 1 8 0Z',
  list: 'M4 6h1m4 0h11M4 12h1m4 0h11M4 18h1m4 0h11',
};
const esc = (value) =>
  String(value ?? '').replace(
    /[&<>"']/g,
    (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c],
  );
const icon = (key, cls = '') =>
  `<svg aria-hidden="true" viewBox="0 0 24 24" class="ico ${cls}"><path d="${icons[key]}"/></svg>`;
const ib = (key, act, label, extra = '') =>
  `<button class="icon small" data-act="${act}" title="${esc(label)}" aria-label="${esc(label)}" ${extra}>${icon(key)}</button>`;
for (const el of document.querySelectorAll('[data-icon]'))
  el.outerHTML = icon(el.dataset.icon, el.className);
$('stars').innerHTML =
  Array.from(
    { length: 47 },
    (_, n) =>
      `<circle cx="${(n * 97 + 43) % 232}" cy="${(n * n * 17 + 31) % 143}" r="${(n % 4) * 0.24 + 0.35}" fill="#c6c0ff" opacity="${0.3 + (n % 7) * 0.09}"/>`,
  ).join('') +
  '<path fill="#e7e1ff" d="m66 52 1.4 5.7L73 59l-5.6 1.4L66 66l-1.4-5.6L59 59l5.6-1.3ZM195 22l1 4 4 1-4 1-1 4-1-4-4-1 4-1Z"/>';
$('waves').innerHTML = Array.from(
  { length: 22 },
  (_, n) =>
    `<path d="M-10 ${102 + n * 4}Q46 ${111 + n * 2} 101 ${147 + n * 2.4}T250 ${155 + n * 2}" stroke="#5c5aa5" opacity=".4"/><path d="M-12 ${164 + n * 2.4}C78 ${190 + n * 2.8} 145 ${111 + n * 4} 240 ${119 + n * 4}" stroke="#887de0" opacity=".45"/>`,
).join('');
const modes = { json: ['code', 'JSON 对比'], table: ['table', '表格对账'], test: ['test', '测试同步'] };
const samples = {
  order: [
    'order',
    '订单接口升级',
    '#baaaff',
    'json',
    'orders-v1.json',
    'orders-v2.json',
    ['/requestId'],
  ],
  config: [
    'gear',
    '环境配置漂移',
    '#80c5ff',
    'json',
    'staging.json',
    'production.json',
    ['/build/timestamp'],
  ],
  stock: ['box', '商品库存盘点', '#ffc090', 'table', 'inventory-old.csv', 'inventory-new.csv', []],
  date: ['calendar', '日期解析移植', '#75debf', 'test', 'old.json', 'new.json', []],
};
const testConfig = JSON.stringify(
  {
    name: '测试同步',
    old: { file: 'old.json', version: 'v1' },
    new: { file: 'new.json', version: 'v2' },
    extract: { cases: '/*', id: ['/id'], input: ['/input'], expected: ['/expected'] },
  },
  null,
  2,
);
function formatOf(name) {
  const ext = name.split('.').pop().toLowerCase();
  return ext === 'ndjson' ? 'jsonl' : ['csv', 'tsv', 'jsonl'].includes(ext) ? ext : 'json';
}
function blank(mode) {
  const table = mode === 'table',
    fmt = table ? 'csv' : 'json';
  return {
    title: '',
    mode,
    left: '',
    right: '',
    ln: 'old.' + fmt,
    rn: 'new.' + fmt,
    lf: fmt,
    rf: fmt,
    key: table ? '/id' : '',
    ignore: [],
    mapping: '[]',
    config: testConfig,
    sample: '',
  };
}
function example(id) {
  const [, title, , mode, ln, rn, ignore] = samples[id];
  return {
    ...blank(mode),
    sample: id,
    title,
    ln,
    rn,
    lf: formatOf(ln),
    rf: formatOf(rn),
    left: assets[ln],
    right: assets[rn],
    ignore,
    key: mode === 'table' ? '/sku' : '',
    mapping: mode === 'test' ? assets['local.json'] : '[]',
    config: mode === 'test' ? assets['config.json'] : testConfig,
  };
}
function size(text) {
  const n = new Blob([text]).size;
  return n < 1024
    ? n + ' B'
    : n < 1048576
      ? (n / 1024).toFixed(1) + ' KB'
      : (n / 1048576).toFixed(1) + ' MB';
}
let workerURL,
  engine,
  engineInput,
  engineReady = false;
let requests = Promise.resolve();
const blockedWorker =
  '浏览器无法启动本地计算线程。请下载完整 HTML，用最新版 Edge、Chrome 或 Firefox 单独打开，或使用命令行版。';

function stopEngine() {
  engine?.terminate();
  engine = engineInput = undefined;
  engineReady = false;
}
function getEngine() {
  if (!engine) {
    workerURL ??= URL.createObjectURL(new Blob([assets.engine], { type: 'text/javascript' }));
    engine = new Worker(workerURL);
  }
  return engine;
}

// One in-flight request at a time prevents unrelated previews, exports and
// column suggestions from consuming each other's replies. The deadline starts
// when the request is dispatched. A failed job must not poison the queue.
function invoke(q, action = 'compare', more = {}) {
  const job = requests.then(() => dispatch(q, action, more));
  requests = job.then(
    () => {},
    () => {},
  );
  return job;
}
function dispatch(q, action, more) {
  return new Promise((resolve, reject) => {
    let w;
    try {
      w = getEngine();
    } catch {
      stopEngine();
      reject(new Error(blockedWorker));
      return;
    }
    const rendering =
      q.mode !== 'test' && ['merged', 'patch', 'undo', 'markdown', 'json', 'csv'].includes(action);
    const reusable = engineInput === q && rendering;
    const message = reusable
      ? { render: action, keep: more.keep || [] }
      : { ...q, action, keep: [], ...more };
    if (action === 'compare' || (rendering && !reusable)) engineInput = undefined;
    const wait = setTimeout(() => {
      if (!$('dialog').open) $('busy').hidden = false;
    }, 300);
    const timeout = setTimeout(() => finish(null, '计算超时，请缩小文件或用命令行处理', true), 45000);
    function finish(result, error, reset = false) {
      clearTimeout(wait);
      clearTimeout(timeout);
      w.onmessage = w.onerror = w.onmessageerror = null;
      if (reset) stopEngine();
      $('busy').hidden = true;
      if (error) reject(new Error(error));
      else resolve(result);
    }
    w.onerror = (event) => {
      event.preventDefault();
      finish(null, engineReady ? '计算线程异常，已重置。请重试或缩小输入。' : blockedWorker, true);
    };
    w.onmessageerror = () => finish(null, '无法读取计算结果，线程已重置，请重试。', true);
    w.onmessage = (event) => {
      try {
        const r = JSON.parse(event.data);
        engineReady = true;
        if (!r.error && (action === 'compare' || rendering) && q.mode !== 'test') engineInput = q;
        finish(r.value, r.error);
      } catch (e) {
        finish(null, e.message, true);
      }
    };
    try {
      w.postMessage(JSON.stringify(message));
    } catch (e) {
      finish(null, e.message, true);
    }
  });
}
let toastTimer;
function notice(message, bad = false) {
  clearTimeout(toastTimer);
  const el = $('toast');
  el.textContent = message;
  el.className = bad ? 'bad' : '';
  el.hidden = false;
  toastTimer = setTimeout(() => (el.hidden = true), bad ? 5500 : 2200);
}
function error(e) {
  if ($('dialog').open && $('error')) {
    $('error').textContent = e.message;
    $('error').hidden = false;
  } else notice(e.message, true);
}
function save(text, name) {
  const a = document.createElement('a'),
    url = URL.createObjectURL(new Blob([text], { type: 'application/octet-stream' }));
  a.href = url;
  a.download = name;
  document.body.append(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 30000);
  notice('已生成 ' + name);
}
async function copy(text) {
  try {
    await navigator.clipboard.writeText(text);
  } catch {
    const tmp = document.createElement('textarea');
    tmp.value = text;
    ($('dialog').open ? $('dialog') : document.body).append(tmp);
    tmp.select();
    const ok = document.execCommand('copy');
    tmp.remove();
    if (!ok) throw new Error('浏览器阻止了复制，请手动选择文本');
  }
  notice('已复制到剪贴板');
}
function highlight(text) {
  if (text.length > 180000) return esc(text);
  const token = /"(?:[^"\\]|\\.)*"(\s*:)?|\b(?:true|false|null)\b|-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?/g;
  let html = '',
    end = 0;
  for (const m of text.matchAll(token)) {
    const type = m[1] ? 'key' : m[0][0] === '"' ? 'string' : /[\d-]/.test(m[0][0]) ? 'number' : 'lit';
    html += esc(text.slice(end, m.index)) + `<span class="j-${type}">${esc(m[0])}</span>`;
    end = m.index + m[0].length;
  }
  return html + esc(text.slice(end));
}
const pointer = (key) => '/' + key.replaceAll('~', '~0').replaceAll('/', '~1');
const parts = (path) =>
  path
    .split('/')
    .slice(1)
    .map((t) => t.replaceAll('~1', '/').replaceAll('~0', '~'));
// The worker pretty-prints one key or item per line. Only keys are decoded
// here. Numeric source lexemes are never converted to JS numbers.
function indexText(text) {
  const lines = text.split('\n'),
    index = new Map(),
    stack = [];
  for (let n = 0; n < lines.length; n++) {
    let line = lines[n].trim().replace(/,$/, '');
    if (line === '}' || line === ']') {
      const parent = stack.pop();
      if (parent) index.get(parent.path).end = n;
      continue;
    }
    const parent = stack.at(-1);
    let path = '';
    if (parent?.array) path = parent.path + '/' + parent.i++;
    else if (parent) {
      const match = /^("(?:[^"\\]|\\.)*")\s*:\s*/.exec(line);
      if (!match) continue;
      line = line.slice(match[0].length);
      path = parent.path + pointer(JSON.parse(match[1]));
    }
    index.set(path, { start: n, end: n });
    if (line === '{' || line === '[') stack.push({ path, array: line === '[', i: 0 });
  }
  return { lines, index };
}
function typeOf(text) {
  if (text === undefined) return '缺失';
  return (
    { '"': 'string', '[': 'array', '{': 'object', t: 'boolean', f: 'boolean', n: 'null' }[text[0]] ||
    'number'
  );
}
function displayPath(path) {
  if (!path) return '根节点';
  return parts(path)
    .map((key, i) =>
      /^\d+$/.test(key)
        ? '[' + key + ']'
        : /^[\p{L}_$][\p{L}\d_$-]*$/u.test(key)
          ? (i ? '.' : '') + key
          : '[' + JSON.stringify(key) + ']',
    )
    .join('');
}
