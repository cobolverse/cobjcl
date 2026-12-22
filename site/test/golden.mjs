// SPDX-License-Identifier: MIT
// The page's runner must list the examples exactly as cobjcl does on Linux:
// the same jobs and listings as tests/golden/.
//   node site/test/golden.mjs build/site
import { readFile, readdir } from 'node:fs/promises';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const site = resolve(process.argv[2] ?? 'build/site');
const { runJob } = await import(pathToFileURL(`${site}/runner.mjs`));
const load = async (name) => ({
  factory: (await import(pathToFileURL(`${site}/wasm/${name}.mjs`))).default,
  wasm: await readFile(`${site}/wasm/${name}.wasm`),
});
const modules = { cobjcl: await load('cobjcl'), paycomp: await load('paycomp') };

const files = {};
for (const group of ['DATA', 'SOURCE']) {
  for (const name of await readdir(`examples/ACME/${group}`)) files[`ACME/${group}/${name}`] = await readFile(`examples/ACME/${group}/${name}`, 'utf8');
}
const sources = { paycomp: files['ACME/SOURCE/PAYCOMP'] };

let failed = 0;
const check = (name, ok, got) => { failed += !ok; console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}`); if (!ok) console.log(got); };
const run = (job, disk = files) => {
  const listing = [];
  const r = runJob({ modules, sources, files: disk, job, clock: '202612220900', print: (c) => listing.push(c) });
  return { ...r, listing: Buffer.from(listing).toString() };
};
const want = async (name, ext, otherwise) => readFile(`tests/golden/${name}.${ext}`, 'utf8').catch(() => otherwise);

for (const name of ['payroll', 'monthend', 'inline', 'blocks', 'block_errors', 'variables', 'jcws', 'logon', 'text_and_time']) {
  const r = run(await readFile(`tests/golden/${name}.in`, 'utf8'));
  check(name, r.listing.replace(/^#J.*\n/gm, '') === await want(name, 'out') && r.status === Number(await want(name, 'rc', 0)), `exit ${r.status}\n${r.listing}`);
}
const spool = run(await readFile('examples/payroll.job', 'utf8')).files;
check('the spool file and the report are on the disk', Object.keys(spool).some((n) => n.startsWith('HPSPOOL/OUT/')) && spool['ACME/DATA/PAY51']?.includes('13,295.00'), Object.keys(spool).join('\n'));
const edited = run(await readFile('examples/payroll.job', 'utf8'), { ...files, 'ACME/SOURCE/PAYCOMP': `${sources.paycomp}      * changed\n` });
check('a changed program is refused, and says why', edited.status === 1 && edited.listing.includes('no COBOL compiler'), edited.listing);
process.exit(failed ? 1 : 0);
