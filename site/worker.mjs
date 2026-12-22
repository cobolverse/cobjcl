// SPDX-License-Identifier: MIT
// Runs jobs off the page's thread, so that a job that never ends can be
// stopped. In: { job, files }. Out: { ready }, { listing }, { done }, { error }.
import { runJob } from './runner.mjs';

async function load(name) {
  const [code, wasm] = await Promise.all([
    import(`./wasm/${name}.mjs`),
    fetch(new URL(`./wasm/${name}.wasm`, import.meta.url)).then((r) => {
      if (!r.ok) throw new Error(`${name}.wasm: ${r.status}`);
      return r.arrayBuffer();
    }),
  ]);
  return { factory: code.default, wasm: new Uint8Array(wasm) };
}

const ready = Promise.all([load('cobjcl'), load('paycomp'),
  fetch(new URL('./examples/SOURCE.PAYCOMP.txt', import.meta.url)).then((r) => r.text())])
  .then(([cobjcl, paycomp, source]) => ({ modules: { cobjcl, paycomp }, sources: { paycomp: source } }));
ready.then(() => postMessage({ ready: true }), (e) => postMessage({ error: String(e?.message ?? e) }));

onmessage = async ({ data }) => {
  const { modules, sources } = await ready;
  const text = new TextDecoder();
  let line = [];
  const send = () => {
    if (line.length) postMessage({ listing: text.decode(Uint8Array.from(line), { stream: true }) });
    line = [];
  };
  try {
    const d = new Date();
    const two = (n) => String(n).padStart(2, '0');
    const { status, files } = runJob({
      modules, sources, files: data.files, job: data.job,
      clock: `${d.getFullYear()}${two(d.getMonth() + 1)}${two(d.getDate())}${two(d.getHours())}${two(d.getMinutes())}`,
      print: (c) => { line.push(c); if (c === 10) send(); },
    });
    send();
    postMessage({ done: true, status, files });
  } catch (e) {
    send();
    postMessage({ error: String(e?.message ?? e) });
  }
};
