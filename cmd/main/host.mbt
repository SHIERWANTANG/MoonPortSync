///|
// Only host I/O lives in JavaScript. Extraction, comparison, exact decimal
// normalization, CLI parsing and report generation all execute MoonBit code.
extern "js" fn read_utf8(path : String) -> FixedArray[String] =
  #| (path) => {
  #|   try {
  #|     const fs = require('node:fs');
  #|     if (fs.statSync(path).size > 32 * 1024 * 1024) return ['Input exceeds 32 MiB: ' + path, ''];
  #|     const bytes = fs.readFileSync(path);
  #|     const text = new TextDecoder('utf-8', {fatal: true}).decode(bytes);
  #|     return ['', text];
  #|   } catch (e) { return [String(e.message), '']; }
  #| }

///|
extern "js" fn write_utf8(path : String, text : String) -> String =
  #| (path, text) => {
  #|   const fs = require('node:fs');
  #|   const tmp = path + '.moonportsync-' + process.pid + '.tmp';
  #|   let created = false;
  #|   try {
  #|     fs.writeFileSync(tmp, text, {encoding: 'utf8', flag: 'wx'});
  #|     created = true;
  #|     fs.renameSync(tmp, path);
  #|     return '';
  #|   } catch (e) {
  #|     if (created) { try { fs.unlinkSync(tmp); } catch {} }
  #|     return String(e.message);
  #|   }
  #| }

///|
extern "js" fn resolve_input(config : String, path : String) -> String =
  #| (config, path) => require('node:path').resolve(require('node:path').dirname(config), path)

///|
extern "js" fn same_file(a : String, b : String) -> Bool =
  #| (a, b) => {
  #|   const fs = require('node:fs'), p = require('node:path');
  #|   const norm = x => { try { return fs.realpathSync(x); } catch { return p.resolve(x); } };
  #|   const x = norm(a), y = norm(b);
  #|   if ((process.platform === 'win32' ? x.toLowerCase() === y.toLowerCase() : x === y)) return true;
  #|   try { const x = fs.statSync(a), y = fs.statSync(b); return x.dev === y.dev && x.ino === y.ino; } catch { return false; }
  #| }

///|
extern "js" fn stderr(text : String) -> Unit =
  #| text => process.stderr.write(text + '\n')

///|
extern "js" fn stdout(text : String) -> Unit =
  #| text => require('node:fs').writeFileSync(1, text, {encoding: 'utf8'})

///|
fn read(path : String) -> String raise {
  let result = read_utf8(path)
  if result[0] != "" {
    raise @sync.Invalid(result[0])
  }
  result[1]
}

///|
// Filesystem traversal only; selection, identities and comparison stay in MoonBit.
extern "js" fn snapshot_files(path : String) -> FixedArray[String] =
  #| path => {
  #|   try {
  #|     const fs = require('node:fs'), p = require('node:path');
  #|     const root = fs.statSync(path);
  #|     if (root.isFile()) return ['', ''];
  #|     if (!root.isDirectory()) throw new Error('Snapshot must be a regular file or directory: ' + path);
  #|     const names = []; let total = 0;
  #|     const walk = (dir, prefix) => {
  #|       for (const entry of fs.readdirSync(dir, {withFileTypes:true}).sort((a,b) => a.name < b.name ? -1 : a.name > b.name ? 1 : 0)) {
  #|         const absolute = p.join(dir, entry.name), relative = prefix + entry.name;
  #|         if (entry.isSymbolicLink()) throw new Error('Snapshot traversal refuses symbolic links: ' + absolute);
  #|         if (entry.isDirectory()) walk(absolute, relative + '/');
  #|         else if (entry.name.toLowerCase().endsWith('.json')) {
  #|           if (!entry.isFile()) throw new Error('Snapshot member is not a regular file: ' + absolute);
  #|           total += fs.statSync(absolute).size;
  #|           names.push(relative);
  #|           if (names.length > 4096 || total > 128 * 1024 * 1024) throw new Error('Snapshot exceeds 4096 JSON files or 128 MiB');
  #|         }
  #|       }
  #|     };
  #|     walk(path, ''); return ['', ...names];
  #|   } catch (e) { return [String(e.message)]; }
  #| }

///|
extern "js" fn path_exists(path : String) -> Bool =
  #| (path) => require('node:fs').existsSync(path)

///|
extern "js" fn output_in_snapshot(output : String, input : String) -> Bool =
  #| (output, input) => {
  #|   const fs = require('node:fs'), p = require('node:path');
  #|   if (!fs.existsSync(input) || !fs.statSync(input).isDirectory()) return false;
  #|   const resolve = raw => {
  #|     let current = p.resolve(raw); const tail = [];
  #|     while (!fs.existsSync(current)) {
  #|       tail.unshift(p.basename(current)); const parent = p.dirname(current);
  #|       if (parent === current) break; current = parent;
  #|     }
  #|     return p.resolve(fs.realpathSync(current), ...tail);
  #|   };
  #|   let root = resolve(input), target = resolve(output);
  #|   if (process.platform === 'win32') { root = root.toLowerCase(); target = target.toLowerCase(); }
  #|   const relative = p.relative(root, target);
  #|   return relative === '' || (!relative.startsWith('..' + p.sep) && relative !== '..' && !p.isAbsolute(relative));
  #| }

///|
fn read_snapshot(
  path : String,
  protected_paths : Array[String],
) -> Array[@sync.SnapshotFile] raise {
  let listed = snapshot_files(path)
  if listed[0] != "" {
    raise @sync.Invalid(listed[0])
  }
  let files : Array[@sync.SnapshotFile] = []
  for i in 1..<listed.length() {
    let name = listed[i]
    let absolute = if name == "" { path } else { path + "/" + name }
    protected_paths.push(absolute)
    files.push({ name, text: read(absolute), })
  }
  files
}
