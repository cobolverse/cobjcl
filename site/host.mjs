// SPDX-License-Identifier: MIT
// The host under cobjcl in a web page.
//
// cobjcl starts programs with CALL "SYSTEM". A page has no shell, so this
// reads the few forms cobjcl writes (src/app/COBJCL.cbl: BUILD-HOST-COMMAND,
// COMPILE-PROGRAM, LIST-GROUP, END-JOB) and does what they say on the
// in-memory disk. Anything else is exit status 127, as from a shell.

// Text to words, with '...' and \x read as sh does. Operators are objects.
export function lex(text) {
  const out = [];
  let word = null;
  const end = () => { if (word !== null) out.push(word); word = null; };
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (c === "'") {
      const close = text.indexOf("'", i + 1);
      if (close < 0) throw new Error('unclosed quote');
      word = (word ?? '') + text.slice(i + 1, close);
      i = close;
    } else if (c === '\\') {
      word = (word ?? '') + (text[++i] ?? '');
    } else if (c === ' ') {
      end();
    } else if (text.startsWith('&&', i)) {
      end(); out.push({ op: '&&' }); i++;
    } else if (text.startsWith('2>&1', i) && word === null) {
      out.push({ op: '2>&1' }); i += 3;
    } else if (text.startsWith('2>', i) && word === null) {
      out.push({ op: '2>' }); i++;
    } else if (c === '<' || c === '>') {
      end(); out.push({ op: c });
    } else {
      word = (word ?? '') + c;
    }
  }
  end();
  return out;
}

// { dir, env, args, stdin, stdout }; paths as written, stdout null for the
// listing.
export function parse(text) {
  const cmd = { dir: null, env: {}, args: [], stdin: null, stdout: null };
  const words = lex(text.replace(/[\s\0]+$/, ''));
  if (words[0] === 'cd' && words[2]?.op === '&&') {
    cmd.dir = words[1];
    words.splice(0, 3);
  }
  while (words.length) {
    const w = words.shift();
    if (typeof w === 'string') {
      const set = /^([A-Za-z_][A-Za-z0-9_]*)=([^]*)$/.exec(w);
      if (set && !cmd.args.length) cmd.env[set[1]] = set[2];
      else if (w !== 'exec' || cmd.args.length) cmd.args.push(w);
    } else if (w.op === '<') cmd.stdin = words.shift();
    else if (w.op === '>') cmd.stdout = words.shift();
    else if (w.op === '2>') words.shift();
    else if (w.op !== '2>&1') throw new Error(`unexpected ${w.op}`);
  }
  return cmd;
}

const MARK = 'cobjcl page program: ';
const same = (a, b) => a.length === b.length && a.every((x, i) => x === b[i]);

// fs: Emscripten's FS of the runner, whose current directory is the root.
// programs: [{ name, source: Uint8Array, run(job) -> exit status }].
// print(bytes): one more piece of the listing.
export function makeSystem({ fs, programs, print }) {
  const text = new TextDecoder();
  const read = (path) => { try { return fs.readFile(path); } catch { return null; } };

  function compile(cmd, emit) {
    const out = cmd.args[cmd.args.indexOf('-o') + 1];
    const source = read(cmd.args.at(-1));
    const program = source && programs.find((p) => same(p.source, source));
    if (!program) {
      emit('This page has no COBOL compiler. It has the examples\' programs, compiled\n'
        + 'beforehand, and this source is not one of them. On your own machine cobjcl\n'
        + 'compiles anything GnuCOBOL does.\n');
      return 1;
    }
    fs.writeFile(out, MARK + program.name);
    return 0;
  }

  function list(dir, emit) {
    let names;
    try { names = fs.readdir(dir); } catch { return 2; }
    for (const name of names.sort()) {
      if (name.startsWith('.')) continue;
      const isDir = fs.isDir(fs.stat(`${dir}/${name}`).mode);
      emit(name + (isDir ? '/' : '') + '\n');
    }
    return 0;
  }

  function removeTree(path) {
    let stat;
    try { stat = fs.lstat(path); } catch { return; }
    if (fs.isDir(stat.mode)) {
      for (const name of fs.readdir(path)) if (name !== '.' && name !== '..') removeTree(`${path}/${name}`);
      fs.rmdir(path);
    } else fs.unlink(path);
  }

  function run(cmd, emit) {
    const found = read(cmd.args[0]);
    if (!found) return 127;
    const label = text.decode(found);
    const program = label.startsWith(MARK) && programs.find((p) => p.name === label.slice(MARK.length));
    if (!program) return 126;
    return program.run({
      args: cmd.args.slice(1), env: cmd.env, cwd: fs.cwd(), fs, emit,
      stdin: cmd.stdin && cmd.stdin !== '/dev/null' ? read(cmd.stdin) ?? new Uint8Array() : new Uint8Array(),
    });
  }

  // The wait status, as system() gives it.
  return function system(command) {
    const home = fs.cwd();
    try {
      const cmd = parse(command);
      if (cmd.dir) fs.chdir(cmd.dir);
      let emit = print;
      let done = () => {};
      if (cmd.stdout === '/dev/null') emit = () => {};
      else if (cmd.stdout) {
        const file = fs.open(cmd.stdout, 'w');
        emit = (piece) => {
          const b = typeof piece === 'string' ? new TextEncoder().encode(piece) : piece;
          fs.write(file, b, 0, b.length);
        };
        done = () => fs.close(file);
      }
      let status;
      switch (cmd.args[0]) {
        case 'cobc': status = compile(cmd, emit); break;
        case 'ls': status = list(cmd.args.at(-1), emit); break;
        case 'rm': removeTree(cmd.args.at(-1)); status = 0; break;
        default: status = run(cmd, emit);
      }
      done();
      return status * 256;
    } catch (e) {
      if (e?.fatal) throw e;
      print(`${e?.message ?? e}\n`);
      return 127 * 256;
    } finally {
      fs.chdir(home);
    }
  };
}
