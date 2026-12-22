// SPDX-License-Identifier: MIT
const $ = (id) => document.getElementById(id);
const JOBS = [
  ['payroll', 'Payroll', 'Compile, run, print'],
  ['monthend', 'Month end', 'A loop, and a week with a bad line'],
  ['inline', 'Cards', 'The data is in the job'],
];
const DISK = ['DATA.EMPWK51', 'DATA.EMPWK52', 'SOURCE.PAYCOMP'];
const LINES = 4000;

const jobs = {};
const given = {};
let files = {};
let fresh = new Set();
let open = { job: 'payroll' };
let worker = null;
let running = false;
let job = 'payroll';

const get = async (path) => {
  const r = await fetch(path);
  if (!r.ok) throw new Error(`${path}: ${r.status}`);
  return r.text();
};
const mpeName = (path) => path.split('/').reverse().join('.');

function keep() {
  if (open.job) jobs[open.job] = $('editor').value;
  else if (!$('editor').readOnly) files[open.file] = $('editor').value;
}

function show(next, saving = true) {
  if (saving) keep();
  open = next;
  const isData = open.file?.includes('/DATA/EMPWK');
  $('editor').value = open.job ? jobs[open.job] : files[open.file];
  $('editor').readOnly = !open.job && !isData;
  $('editor').scrollTop = 0;
  $('what').textContent = open.job ? `${open.job.toUpperCase()}.JOB` : mpeName(open.file);
  $('note').textContent = open.job ? JOBS.find((j) => j[0] === open.job)[2] : isData ? 'Can be changed' : 'Read only';
  draw();
}

function button(label, pressed, click, name = '') {
  const b = document.createElement('button');
  b.type = 'button';
  b.textContent = label;
  b.className = name;
  b.setAttribute('aria-pressed', pressed);
  b.onclick = click;
  return b;
}

function draw() {
  $('jobs').replaceChildren(...JOBS.map(([id, label]) => button(label, open.job === id, () => show({ job: id }))));
  $('files').replaceChildren(...Object.keys(files).sort().map((path) => button(mpeName(path), open.file === path, () => {
    show({ file: path });
    $('editor').scrollIntoView({ block: 'nearest' });
  }, fresh.has(path) ? 'new' : '')));
}

function addListing(text) {
  const box = $('listing');
  const atEnd = box.scrollHeight - box.scrollTop - box.clientHeight < 40;
  for (const line of text.replace(/\n$/, '').split('\n')) {
    if (box.childElementCount >= LINES) { stop(`Stopped after ${LINES} lines`); return; }
    const row = document.createElement('span');
    row.textContent = line;
    if (/^:/.test(line)) row.className = 'cmd';
    if (/\(CIERR \d+\)|JOB FLUSHED/.test(line)) row.className = 'bad';
    box.append(row);
  }
  if (atEnd) box.scrollTop = box.scrollHeight;
}

function idle(state, result) {
  running = false;
  $('run').textContent = 'Run the job';
  $('run').disabled = false;
  $('state').textContent = state;
  if (result !== undefined) $('result').textContent = result;
}

function startWorker() {
  worker = new Worker(new URL('./worker.mjs', import.meta.url), { type: 'module' });
  worker.onmessage = ({ data }) => {
    if (data.ready && !running) idle('Ctrl+Enter runs it too');
    if (data.listing && running) addListing(data.listing);
    if (data.error) {
      idle('The runner failed', data.error);
      worker.terminate();
      startWorker();
    }
    if (data.done && running) {
      fresh = new Set(Object.keys(data.files).filter((p) => !(p in files)));
      // what the reader is looking at may be gone now
      const gone = open.file && !(open.file in data.files);
      files = data.files;
      if (open.file && !gone) $('editor').value = files[open.file];
      if (gone) show({ job }, false); else draw();
      idle('Done', ['Exit 0: every job ended well', 'Exit 1: a job was flushed', 'Exit 2: nothing could run'][data.status] ?? `Exit ${data.status}`);
    }
  };
  worker.onerror = (e) => { $('state').textContent = `This browser can't start the runner: ${e.message ?? 'no module workers'}`; };
}

function stop(why) {
  worker.terminate();
  startWorker();
  idle(why, 'Stopped');
}

function run() {
  if (running) { stop('Stopped'); return; }
  if ($('run').disabled) return;
  keep();
  if (open.job) job = open.job;
  running = true;
  fresh = new Set();
  // each run starts from the examples' files, with the reader's data
  const disk = {};
  for (const path of Object.keys(given)) disk[path] = files[path] ?? given[path];
  files = disk;
  $('listing').replaceChildren();
  $('result').textContent = '';
  $('run').textContent = 'Stop';
  $('state').textContent = `Running ${job.toUpperCase()}.JOB`;
  worker.postMessage({ job: jobs[job], files });
}

$('run').onclick = run;
$('editor').addEventListener('keydown', (e) => {
  if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); run(); }
});

try {
  await Promise.all([
    ...JOBS.map(async ([id]) => { jobs[id] = await get(`examples/${id}.job`); }),
    ...DISK.map(async (name) => { given[`ACME/${name.replace('.', '/')}`] = await get(`examples/${name}.txt`); }),
  ]);
  files = { ...given };
  $('editor').value = jobs.payroll;
  show({ job: 'payroll' });
  startWorker();
} catch (e) {
  $('state').textContent = `Couldn't load the examples (${e.message})`;
}
