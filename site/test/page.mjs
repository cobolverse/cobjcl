// SPDX-License-Identifier: MIT
// Opens the built page in Chrome and uses it.
//   node site/test/page.mjs build/site [DIRECTORY FOR SCREENSHOTS]
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { extname, join, resolve } from 'node:path';

const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright-core');
const dir = resolve(process.argv[2] ?? 'build/site');
const shots = process.argv[3];
const TYPE = { '.html': 'text/html', '.css': 'text/css', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.svg': 'image/svg+xml' };
const server = createServer(async (q, r) => {
  // under /cobjcl/, as on GitHub Pages: a link to /x would break there
  const path = new URL(q.url, 'http://x').pathname.replace(/^\/cobjcl\//, '') || 'index.html';
  try {
    const body = await readFile(join(dir, path));
    r.writeHead(200, { 'content-type': TYPE[extname(path)] ?? 'text/plain' });
    r.end(body);
  } catch { r.writeHead(404); r.end(); }
}).listen(0, '127.0.0.1');
await new Promise((ok) => { server.once('listening', ok); });
const options = process.env.CHROME ? { executablePath: process.env.CHROME, args: ['--no-sandbox'] } : {};
const browser = await chromium.launch(options);
const errors = [];
let failed = 0;
const check = (name, ok, got = '') => { failed += !ok; console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${ok ? '' : `: ${got}`}`); };

for (const [label, viewport] of [['desktop', { width: 1280, height: 900 }], ['phone', { width: 390, height: 844 }]]) {
  const page = await browser.newPage({ viewport, deviceScaleFactor: 2 });
  page.on('pageerror', (e) => errors.push(`${label}: ${e.message}`));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(`${label}: ${m.text()}`); });
  await page.goto(`http://127.0.0.1:${server.address().port}/cobjcl/`);
  const ready = () => page.waitForFunction(() => document.querySelector('#run').textContent === 'Run the job' && !document.querySelector('#run').disabled, null, { timeout: 30000 });
  await ready();
  const wide = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
  check(`${label}: nothing sticks out sideways`, wide <= 0, wide);
  const listing = () => page.locator('#listing').innerText();
  const run = async () => { await page.click('#run'); await ready(); return listing(); };

  let text = await run();
  check(`${label}: the payroll runs`, text.includes('13,295.00') && text.includes('END OF JOB'), text);
  check(`${label}: exit 0`, (await page.innerText('#result')).startsWith('Exit 0'), await page.innerText('#result'));
  if (shots) await page.screenshot({ path: `${shots}/${label}.png`, fullPage: true });

  await page.click('#files button:has-text("PAY51.DATA.ACME")');
  check(`${label}: the report is on the disk`, (await page.inputValue('#editor')).includes('HOPPER GRACE'));

  await page.click('#files button:has-text("EMPWK51.DATA.ACME")');
  await page.fill('#editor', 'LOVELACE ADA  40 10000\n');
  text = await run();
  check(`${label}: changed data is used`, text.includes('LOVELACE ADA') && !text.includes('HOPPER'), text);

  await page.click('#jobs button:has-text("Month end")');
  text = await run();
  check(`${label}: the month end finds the bad week`, text.includes('LOOK AT WEEK 52') && text.includes('BAD LINE FOR SAMMET'), text);

  await page.click('#jobs button:has-text("Cards")');
  await page.fill('#editor', '!JOB T,MGR.ACME\n!RUN NOSUCH\n!EOJ\n');
  text = await run();
  check(`${label}: a flushed job says so`, text.includes('FLUSHED') && (await page.innerText('#result')).startsWith('Exit 1'), text);

  await page.fill('#editor', '!JOB T,MGR.ACME\n!WHILE TRUE\n!  SETVAR A 1\n!ENDWHILE\n!EOJ\n');
  await page.click('#run');
  await page.waitForTimeout(700);
  if (await page.innerText('#run') === 'Stop') await page.click('#run');
  await ready();
  check(`${label}: a job without end can be stopped`, (await page.innerText('#result')) === 'Stopped');
  await page.close();
}
check('no errors on the page', errors.length === 0, errors.join('\n     '));
await browser.close();
server.close();
process.exit(failed ? 1 : 0);
