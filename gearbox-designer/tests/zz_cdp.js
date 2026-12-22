// node zz_cdp.js <port> <seconds> <out file> : a CPU profile of the app's window over the debugging port of its browser;
// the functions that took the time, busiest first
const http = require('http'), crypto = require('crypto'), fs = require('fs');
const [port, secs, out] = [process.argv[2], +process.argv[3] || 8, process.argv[4]];
const say = (s) => { s += '\n'; if (out) { fs.appendFileSync(out, s); } else { process.stdout.write(s); } };
setTimeout(() => { say('  profile: no answer of the browser'); process.exit(1); }, (secs + 60) * 1000);
http.get({ host: '127.0.0.1', port, path: '/json' }, (r) => { let b = ''; r.on('data', (d) => b += d); r.on('end', () => go(JSON.parse(b))); })
  .on('error', (e) => { say('  profile: ' + e.message); process.exit(1); });
function go(list) {
  const pages = list.filter((t) => t.type === 'page' && t.webSocketDebuggerUrl);
  const t = pages.find((p) => /uifigure|Turboprop|figure/i.test(p.url + p.title)) || pages[0];
  if (!t) { say('  profile: no page in ' + JSON.stringify(list.map((p) => [p.type, p.title]))); process.exit(1); }
  const u = new URL(t.webSocketDebuggerUrl), key = crypto.randomBytes(16).toString('base64');
  const q = http.request({ host: u.hostname, port: u.port, path: u.pathname, headers: { Connection: 'Upgrade', Upgrade: 'websocket', 'Sec-WebSocket-Version': 13, 'Sec-WebSocket-Key': key } });
  q.on('response', (r) => { say('  profile: refused ' + r.statusCode); process.exit(1); });
  q.on('upgrade', (r, s, head) => {
    let buf = head || Buffer.alloc(0), parts = [], id = 0; const wait = {};
    const send = (method, params) => new Promise((ok) => {
      const p = Buffer.from(JSON.stringify({ id: ++id, method, params: params || {} })), m = crypto.randomBytes(4);
      const h = p.length < 126 ? Buffer.from([0x81, 0x80 | p.length]) : Buffer.from([0x81, 0xfe, p.length >> 8, p.length & 255]);
      wait[id] = ok; s.write(Buffer.concat([h, m, p.map((c, i) => c ^ m[i % 4])]));
    });
    const eat = () => { for (;;) {
      if (buf.length < 2) { return; }
      let n = buf[1] & 127, o = 2;
      if (n === 126) { if (buf.length < 4) { return; } n = buf.readUInt16BE(2); o = 4; } else if (n === 127) { if (buf.length < 10) { return; } n = Number(buf.readBigUInt64BE(2)); o = 10; }
      if (buf.length < o + n) { return; }
      parts.push(buf.subarray(o, o + n)); const fin = buf[0] & 128; buf = buf.subarray(o + n);
      if (fin) { let j = {}; try { j = JSON.parse(Buffer.concat(parts).toString()); } catch (e) { } parts = []; if (j.id && wait[j.id]) { wait[j.id](j.result || j); } }
    } };
    s.on('data', (d) => { buf = Buffer.concat([buf, d]); eat(); }); eat();
    (async () => {
      const t0 = Date.now(); await send('Performance.enable'); await send('Profiler.enable'); await send('Profiler.setSamplingInterval', { interval: 1000 });
      const m0 = (await send('Performance.getMetrics')).metrics; await send('Profiler.start'); const wait0 = Date.now() - t0;
      await new Promise((ok) => setTimeout(ok, secs * 1000));
      const P = (await send('Profiler.stop')).profile, m1 = (await send('Performance.getMetrics')).metrics, self = {}, tree = {}, by = {};
      P.nodes.forEach((n) => { by[n.id] = n; }); const parent = {}; P.nodes.forEach((n) => (n.children || []).forEach((c) => { parent[c] = n.id; }));
      const name = (n) => (n.callFrame.functionName || 'anonymous') + '@' + n.callFrame.url.split('/').pop().slice(0, 40) + ':' + (n.callFrame.lineNumber + 1);
      let all = 0; P.samples.forEach((sm, i) => { const d = Math.max(0, P.timeDeltas[i]) / 1000; all += d; const k = name(by[sm]); self[k] = (self[k] || 0) + d;
        const seen = {}; for (let x = sm; x; x = parent[x]) { const y = name(by[x]); if (!seen[y]) { seen[y] = 1; tree[y] = (tree[y] || 0) + d; } } });
      const g = (k) => (m1.find((x) => x.name === k) || {}).value - (m0.find((x) => x.name === k) || {}).value;
      say(`  profile ${Math.round(all)} ms (browser answered after ${wait0} ms) of ${t.title}: script ${g('ScriptDuration').toFixed(1)} s, layout ${g('LayoutDuration').toFixed(1)} s in ${g('LayoutCount')}, style ${g('RecalcStyleDuration').toFixed(1)} s in ${g('RecalcStyleCount')}, tasks ${g('TaskDuration').toFixed(1)} s`);
      const top = (o, n) => Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, n).map(([k, v]) => `${Math.round(v)} ${k}`).join(' | ');
      say('    self: ' + top(self, 12)); say('    with callees: ' + top(tree, 28)); process.exit(0);
    })();
  });
  q.end();
}
