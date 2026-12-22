// SPDX-License-Identifier: MIT
// Runs a job stream on an in-memory disk: cobjcl.wasm is the COBOL in src/,
// compiled, and host.mjs stands in for the shell it starts programs with.
// Works in a worker and in node.
import { makeSystem } from './host.mjs';

const ROOT = '/files';

// One run of a compiled COBOL program; the exit status. It has to be done
// when this returns, because cobjcl waits inside CALL "SYSTEM". The modules
// are built so that everything up to callMain happens at once: Emscripten
// fills in `m` before the factory returns its promise.
function run({ factory, wasm }, { args, env, stdin, print, cwd, disk, after, system }) {
  let at = 0;
  const m = { wasmBinary: wasm, noInitialRun: true, system, thisProgram: 'program' };
  m.preRun = [() => {
    Object.assign(m.ENV, env);
    m.FS.init(() => (at < stdin.length ? stdin[at++] : null), print, print);
  }];
  factory(m);
  disk(m.FS);
  m.FS.chdir(cwd);
  let status;
  try {
    status = m.callMain(args) ?? 0;
  } catch (e) {
    if (e?.name !== 'ExitStatus') throw e;
    status = e.status;
  }
  after?.(m.FS);
  return status;
}

function walk(fs, dir, visit) {
  for (const name of fs.readdir(dir)) {
    if (name === '.' || name === '..') continue;
    const path = `${dir}/${name}`;
    if (fs.isDir(fs.stat(path).mode)) {
      visit(path, null);
      walk(fs, path, visit);
    } else visit(path, fs.readFile(path));
  }
}

function copyDisk(from, to) {
  to.mkdirTree(ROOT);
  walk(from, ROOT, (path, data) => (data ? to.writeFile(path, data) : to.mkdirTree(path)));
}

// runJob({ modules, sources, files, job, clock, print }) -> { status, files }
//   modules  { cobjcl, NAME... }: { factory, wasm }
//   sources  { NAME: text }: what each of the other modules was compiled from
//   files    { 'ACCOUNT/GROUP/NAME': text }: the disk before
//   print    gets the listing, a character code at a time
export function runJob({ modules, sources, files, job, clock, print }) {
  const text = new TextDecoder();
  const bytes = new TextEncoder();
  let system = null;

  const programs = Object.keys(sources).map((name) => ({
    name,
    source: bytes.encode(sources[name]),
    run: ({ args, env, cwd, fs, stdin, emit }) => {
      const listing = [];
      const status = run(modules[name], {
        args, env, stdin, cwd,
        print: (c) => { if (c !== null) listing.push(c); },
        disk: (own) => copyDisk(fs, own),
        after: (own) => copyDisk(own, fs),
      });
      emit(Uint8Array.from(listing));
      return status;
    },
  }));

  const out = {};
  const status = run(modules.cobjcl, {
    args: ['--root', ROOT, '-'],
    env: clock ? { COBJCL_CLOCK: clock } : {},
    stdin: bytes.encode(job),
    cwd: '/',
    print: (c) => { if (c !== null) print(c); },
    disk: (fs) => {
      fs.mkdirTree(ROOT);
      for (const [name, data] of Object.entries(files)) {
        const path = `${ROOT}/${name}`;
        fs.mkdirTree(path.slice(0, path.lastIndexOf('/')));
        fs.writeFile(path, data);
      }
      system = makeSystem({
        fs, programs,
        print: (piece) => { for (const c of typeof piece === 'string' ? bytes.encode(piece) : piece) print(c); },
      });
    },
    system: (command) => system(command),
    after: (fs) => walk(fs, ROOT, (path, data) => {
      const name = path.slice(ROOT.length + 1);
      if (data && !name.startsWith('.')) out[name] = text.decode(data);
    }),
  });
  return { status, files: out };
}
