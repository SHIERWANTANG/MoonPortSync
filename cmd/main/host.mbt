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
