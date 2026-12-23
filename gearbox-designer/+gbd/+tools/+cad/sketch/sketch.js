'use strict';
// The view of the drawing workspace. MATLAB (gbd.tools.cad.SketchPage) holds the drawing and
// the tools. It sends three things: Setup (ribbon, texts, commands), Drawing (the entities
// that changed) and State (tool, selection, layers, settings). The view draws them, zooms,
// pans, finds the snap point under the cursor and shows the line to it, all without MATLAB.
// A click, a typed line or a setting goes back as one message {op, ...}.
// Lengths in mm, y up; screen pixels, y down.

const $ = id => document.getElementById(id);
const RAD = Math.PI / 180, SNAP = 9, HIT = 6, RULER = 22, CAP = 2048 / 1467;   // font size over height of the capitals
const ORDER = ['endpoint', 'midpoint', 'centre', 'intersection', 'quadrant', 'perpendicular', 'tangent', 'nearest', 'grid'];
const base = $('base'), over = $('over'), gb = base.getContext('2d'), go = over.getContext('2d');
const line = $('command');
let H = null, T = {}, lang = 'tr', setupData = null;
let st = { tool: 'select', wants: 'select', view: { tool: 'select', pts: [], from: null, ortho: null }, modes: [], allModes: [],
  sel: [], picks: [], grips: [], layers: [], options: [], fields: [], ties: [], paperFields: [], paper: null, undo: 0, redo: 0 };
const doc = new Map();                    // id -> {id, type, layer, pc, marks, box}
let W = 100, G = 100, dpr = 1;            // the canvas [px]
const v = { s: 3, x: -60, y: -40 };       // px per mm, the world point of the lower left corner
let cur = null, snap = null, hover = null, drag = null, fitted = [-20, -20, 180, 100], hand = false, dark = true, showGrid = true, showPaper = false, paperOpen = false;
let past = [], pastAt = 0, words = [], wordAt = -1, queued = false, lastDown = { t: 0, x: 0, y: 0 };

// ---------------------------------------------------------------- small helpers
const list = x => Array.isArray(x) ? x : (x === null || x === undefined ? [] : [x]);
const t = k => T[k] || k;
const X = x => (x - v.x) * v.s, Y = y => G - (y - v.y) * v.s;
const world = (x, y) => [v.x + x / v.s, v.y + (G - y) / v.s];
const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
const mod = (a, b) => ((a % b) + b) % b;
function num(x, d) {                      // a number in the language of the page
  let s = x.toFixed(d === undefined ? 2 : d);
  if (/^-0[.0]*$/.test(s)) s = s.slice(1);
  return lang === 'tr' ? s.replace('.', ',') : s;
}
const short = (x, d) => num(x, d).replace(/([.,]\d*?)0+$/, '$1').replace(/[.,]$/, '');
function send(o) { if (H) H.sendEventToMATLAB('Do', JSON.stringify(o)); }
function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined) e.textContent = text;
  return e;
}
function later() { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; drawOver(); }); } }

// ---------------------------------------------------------------- colours
const INK = { 1: '#ff5a52', 2: '#ffe14d', 3: '#4fd66b', 4: '#3fd9e8', 5: '#6f8cff', 6: '#f06ce6', 7: '#f2f5f8', 8: '#8d99a6', 9: '#c3ccd5' };
const PALE = { 1: '#c4271d', 2: '#8f6a00', 3: '#157a36', 4: '#0b7285', 5: '#2446c9', 6: '#a3219b', 7: '#1d2733', 8: '#5b6675', 9: '#8590a0' };
function ink(c) {                         // an AutoCAD colour number on the dark or the light sheet
  const own = dark ? INK : PALE;
  if (own[c]) return own[c];
  if (c >= 250) { const g = Math.round((c - 250) / 5 * 100); return `hsl(0,0%,${dark ? 40 + g * 0.55 : g * 0.6}%)`; }
  const hue = Math.floor(c / 10 - 1) * 15, shade = Math.floor((c % 10) / 2);
  return `hsl(${hue},${c % 2 ? 55 : 95}%,${dark ? 66 - shade * 6 : 42 - shade * 5}%)`;
}
const DASH = { continuous: [], center: [18, 4, 4, 4], hidden: [8, 5], phantom: [18, 4, 4, 4, 4, 4] };
const theme = () => dark
  ? { sheet: '#212b36', fine: '#293542', coarse: '#33424f', x: '#a8433f', y: '#3d8f52', ruler: '#2b3743', tick: '#8fa0b2', paper: '#7f93a8', over: '#ff8a80', sel: '#4aa8ff', hover: '#ffb14a', ghost: '#dbe7f3', snap: '#7dff9b' }
  : { sheet: '#ffffff', fine: '#f0f3f6', coarse: '#dde3ea', x: '#d98a86', y: '#86bd95', ruler: '#eef1f5', tick: '#5b6675', paper: '#8a97a6', over: '#c4271d', sel: '#0b6bd3', hover: '#d97706', ghost: '#33455a', snap: '#0c8a3a' };

// ---------------------------------------------------------------- messages from MATLAB
function setup(htmlComponent) {
  H = htmlComponent;
  const on = (name, f) => H.addEventListener(name, e => f(JSON.parse(e.Data)));
  on('Setup', onSetup);
  on('Drawing', onDrawing);
  on('State', onState);
  on('Fit', () => { fit(); });
  on('Focus', () => { over.focus(); });
  on('Offer', offer);
  on('Panel', () => { $('side').classList.remove('off'); resize(); });
  on('Mouse', byHand);
  on('Key', k => { document.dispatchEvent(new KeyboardEvent('keydown', { key: k.key, ctrlKey: !!k.ctrl, bubbles: true, cancelable: true })); });
  window.addEventListener('error', e => send({ op: 'trouble', text: `${e.message} (${e.lineno}:${e.colno})` }));
  send({ op: 'ready' });
  over.focus();
}
function byHand(m) {                      // a mouse for the tests: kind 'move', 'down', 'up' or 'wheel' at the point p [mm]
  const r = over.getBoundingClientRect(), o = { clientX: r.left + X(m.p[0]), clientY: r.top + Y(m.p[1]), button: m.button || 0, ctrlKey: !!m.ctrl, shiftKey: !!m.shift, pointerId: 1, bubbles: true, cancelable: true };
  if (m.kind === 'wheel') over.dispatchEvent(new WheelEvent('wheel', { ...o, deltaY: m.delta }));
  else over.dispatchEvent(new PointerEvent('pointer' + m.kind, o));
}

function onSetup(s) {
  setupData = s; T = s.text; lang = s.lang;
  document.documentElement.lang = lang;
  buildRibbon(); buildNav(); buildBy();
  line.placeholder = t('command');
  $('help').classList.remove('on');
}

function onDrawing(d) {
  if (d.whole) doc.clear();
  for (const id of list(d.gone)) doc.delete(id);
  const names = list(d.layers), ids = list(d.ids), types = list(d.types), own = list(d.own);
  ids.forEach((id, k) => {
    const old = doc.get(id), e = { id, type: types[k], layer: names[own[k] - 1], pc: [], marks: [] };
    if (old) Object.assign(old, e); else doc.set(id, e);
  });
  const P = list(d.P), I = list(d.I), L = list(d.L), N = list(d.N);
  for (let k = 0; k < I.length; k++) {
    const q = P.slice(9 * k, 9 * k + 9), e = doc.get(I[k]);
    e.pc.push({ a: [q[0], q[1]], b: [q[2], q[3]], c: [q[4], q[5]], r: q[6], a0: q[7], sw: q[8], layer: names[L[k] - 1], n: N[k] });
  }
  for (const m of list(d.marks)) {
    const e = doc.get(m.i);
    for (const x of list(m.x)) e.marks.push(markOf(x, names[m.l - 1]));
  }
  for (const id of ids) boxOf(doc.get(id));
  drawBase();
}

function markOf(x, layer) {
  if (!Array.isArray(x)) {
    go.font = '100px Arial';
    const w = go.measureText(x.s).width / 100 * x.h * CAP;
    const dx = { l: 0, c: -w / 2, r: -w }[x.a[0]], dy = { b: 0, m: -x.h / 2, t: -x.h }[x.a[1]], d = turned([dx, dy], x.r);
    return { k: 't', s: x.s, p: [x.p[0] + d[0], x.p[1] + d[1]], h: x.h, w, a: x.r, layer };
  }
  if (x[0] === 0) { const p = []; for (let i = 1; i < x.length; i += 2) p.push([x[i], x[i + 1]]); return { k: 'l', p, layer }; }
  if (x[0] === 1) return { k: 'c', c: [x[1], x[2]], r: x[3], layer };
  return { k: 'a', c: [x[1], x[2]], r: x[3], a0: x[4], sw: x[5] - x[4], layer };
}

function turned(d, a) { const c = Math.cos(a * RAD), s = Math.sin(a * RAD); return [c * d[0] - s * d[1], s * d[0] + c * d[1]]; }
const corners = (m, down) => [[0, -down * m.h], [m.w, -down * m.h], [m.w, m.h], [0, m.h]].map(d => { const q = turned(d, m.a); return [m.p[0] + q[0], m.p[1] + q[1]]; });

function pieceBox(q) {
  if (q.r === 0) return [Math.min(q.a[0], q.b[0]), Math.min(q.a[1], q.b[1]), Math.max(q.a[0], q.b[0]), Math.max(q.a[1], q.b[1])];
  const b = [Math.min(q.a[0], q.b[0]), Math.min(q.a[1], q.b[1]), Math.max(q.a[0], q.b[0]), Math.max(q.a[1], q.b[1])];
  [[1, 0], [0, 1], [-1, 0], [0, -1]].forEach((d, k) => {
    if (onArc(q, 90 * k)) { const x = q.c[0] + q.r * d[0], y = q.c[1] + q.r * d[1]; b[0] = Math.min(b[0], x); b[1] = Math.min(b[1], y); b[2] = Math.max(b[2], x); b[3] = Math.max(b[3], y); }
  });
  return b;
}
function boxOf(e) {
  const b = [Infinity, Infinity, -Infinity, -Infinity];
  const add = c => { b[0] = Math.min(b[0], c[0]); b[1] = Math.min(b[1], c[1]); b[2] = Math.max(b[2], c[2]); b[3] = Math.max(b[3], c[3]); };
  for (const q of e.pc) { q.box = pieceBox(q); add(q.box); }
  for (const m of e.marks) {
    if (m.k === 't') corners(m, 0.25).forEach(p => add([p[0], p[1], p[0], p[1]]));
    else if (m.k === 'l') m.p.forEach(p => add([p[0], p[1], p[0], p[1]]));
    else add([m.c[0] - m.r, m.c[1] - m.r, m.c[0] + m.r, m.c[1] + m.r]);
  }
  e.box = b;
}

function onState(s) {
  s.view.pts = list(s.view.pts); s.view.from = list(s.view.from)[0] || null; s.view.ortho = list(s.view.ortho)[0] || null;
  if (Array.isArray(s.view.base)) s.view.base = null;     // MATLAB sends [] for none
  if (Array.isArray(s.note)) s.note = null;
  for (const k of ['modes', 'allModes', 'sel', 'picks', 'grips', 'layers', 'options', 'fields', 'ties', 'paperFields']) s[k] = list(s[k]);
  s.view.bulges = list(s.view.bulges); s.view.via = list(s.view.via)[0] || null; s.view.way = Array.isArray(s.view.way) ? null : s.view.way;
  s.paper.block = list(s.paper.block).length ? s.paper.block : null; s.paper.at = list(s.paper.at).length ? s.paper.at : null;
  const before = JSON.stringify([st.layers, st.paper]), tool = st.tool, wanted = st.wants;
  st = s;
  st.byName = {};
  st.layers.forEach(y => { st.byName[y.name] = y; });
  $('tool').textContent = s.title;
  $('ask').textContent = s.ask;
  $('file').textContent = s.file + (s.changed ? ' *' : '');
  $('file').title = s.changed ? t('unsaved') : '';
  const n = $('note');
  n.className = s.note ? 'on ' + s.note.tone : '';
  n.textContent = s.note ? s.note.text : '';
  line.classList.toggle('wanted', s.wants === 'text');
  if (s.wants === 'text' && wanted !== 'text') line.focus();
  if (tool !== s.tool) closeFloats();
  $('counts').textContent = t('objects').replace('%s', s.count) + ' · ' + t('on_layer').replace('%s', (st.layers.find(y => y.current) || {}).title || '');
  markRibbon(); buildOptions(); buildLayers(); buildFields(); buildPaper();
  over.className = hand ? 'pan' : (['select', 'pick'].includes(s.wants) ? 'pick' : '');
  if (before !== JSON.stringify([st.layers, st.paper])) drawBase();
  find(); drawOver();
}

// ---------------------------------------------------------------- the sheet
function resize() {
  const r = $('sheet').getBoundingClientRect(), old = G;
  W = Math.max(50, Math.round(r.width)); G = Math.max(50, Math.round(r.height)); dpr = window.devicePixelRatio || 1;
  for (const c of [base, over]) { c.width = W * dpr; c.height = G * dpr; }
  if (fitted) fitTo(fitted);              // nobody has zoomed since: the same part of the drawing
  else { v.y -= (G - old) / v.s; drawBase(); }
  drawOver();
}

const join = (a, b) => [Math.min(a[0], b[0]), Math.min(a[1], b[1]), Math.max(a[2], b[2]), Math.max(a[3], b[3])];
function extent() {                       // the box of what is seen, null for an empty drawing
  let b = [Infinity, Infinity, -Infinity, -Infinity];
  for (const e of doc.values()) if (visible(e.layer) && e.box[0] <= e.box[2]) b = join(b, e.box);
  return b[0] <= b[2] ? b : null;
}
function fit() {
  let b = extent();
  if (showPaper && st.paper) { const o = paperOf().o, s = st.paper.s, z = [o[0], o[1], o[0] + st.paper.w / s, o[1] + st.paper.h / s]; b = b ? join(b, z) : z; }
  fitTo(b || [-20, -20, 180, 100]);
}
function paperOf() {                      // the corner of the paper and whether the drawing fits, as gbd.sketch.out.layout
  const P = st.paper, s = P.s, b = extent() || [0, 0, 0, 0], A = P.area, B = P.block, SAME = 1e-6, need = [(b[2] - b[0]) * s, (b[3] - b[1]) * s];
  const clear = c => c[0] >= A[0] - SAME && c[1] >= A[1] - SAME && c[2] <= A[2] + SAME && c[3] <= A[3] + SAME
    && (!B || c[0] >= B[2] - SAME || c[2] <= B[0] + SAME || c[1] >= B[3] - SAME || c[3] <= B[1] + SAME);
  if (P.at) return { o: P.at, fits: clear([(b[0] - P.at[0]) * s, (b[1] - P.at[1]) * s, (b[2] - P.at[0]) * s, (b[3] - P.at[1]) * s]) };
  const free = B ? [A, [A[0], B[3], A[2], A[3]], [A[0], A[1], B[0], A[3]]] : [A];
  let first = null;
  for (const f of free) {
    const c = [(f[0] + f[2] - need[0]) / 2, (f[1] + f[3] - need[1]) / 2], r = { o: [b[0] - c[0] / s, b[1] - c[1] / s], fits: clear([c[0], c[1], c[0] + need[0], c[1] + need[1]]) };
    if (r.fits) return r;
    first = first || r;
  }
  return first;
}
function drawPaper(g, c) {                // the edge of the paper, the frame and the title block
  if (!st.paper) return;
  const P = st.paper, z = paperOf(), box = (r, w, dash) => {
    g.lineWidth = w; g.setLineDash(dash || []);
    g.strokeRect(X(z.o[0] + r[0] / P.s), Y(z.o[1] + r[3] / P.s), (r[2] - r[0]) / P.s * v.s, (r[3] - r[1]) / P.s * v.s);
  };
  g.save();
  g.strokeStyle = z.fits ? c.paper : c.over; g.fillStyle = dark ? 'rgba(255,255,255,.035)' : 'rgba(11,107,211,.03)';
  g.fillRect(X(z.o[0]), Y(z.o[1] + P.h / P.s), P.w / P.s * v.s, P.h / P.s * v.s);
  box([0, 0, P.w, P.h], 1.4);
  if (P.frame) { box(P.area, 1.4); box(P.block, 1.1); } else box(P.area, 1, [4, 5]);
  g.restore();
}
function fitTo(b) {
  fitted = b;
  const w = Math.max(b[2] - b[0], 1e-3), h = Math.max(b[3] - b[1], 1e-3), room = 0.9;
  v.s = Math.min((W - RULER) * room / w, (G - RULER) * room / h);
  v.s = Math.min(Math.max(v.s, 1e-4), 1e5);
  v.x = (b[0] + b[2]) / 2 - (W + RULER) / 2 / v.s;
  v.y = (b[1] + b[3]) / 2 - (G - RULER) / 2 / v.s;
  drawBase(); drawOver();
}

function zoom(f, x, y) {
  const p = world(x, y);
  v.s = Math.min(Math.max(v.s * f, 1e-4), 1e5);
  v.x = p[0] - x / v.s; v.y = p[1] - (G - y) / v.s;
  fitted = null;
  drawBase(); find(); later();
}

const visible = name => { const y = st.byName && st.byName[name]; return !y || y.visible; };
function gridStep() {                     // the fine grid, 1, 2 or 5 times a power of ten, 10 px apart at least
  const p = Math.pow(10, Math.floor(Math.log10(10 / v.s)));
  for (const m of [1, 2, 5, 10]) if (p * m * v.s >= 10) return [p * m, m === 5 ? 10 : (m === 2 ? 5 : 10)];
  return [p * 10, 10];
}

function drawBase() {
  const c = theme(), g = gb;
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  g.setLineDash([]);
  g.fillStyle = c.sheet; g.fillRect(0, 0, W, G);
  const [step, big] = gridStep(), lo = world(0, G), hi = world(W, 0);
  const half = x => Math.round(x) + 0.5;
  if (showGrid) {
    for (const coarse of [false, true]) {
      g.beginPath();
      const d = coarse ? step * big : step;
      for (let i = Math.ceil(lo[0] / d); i * d <= hi[0]; i++) { const x = half(X(i * d)); g.moveTo(x, 0); g.lineTo(x, G); }
      for (let i = Math.ceil(lo[1] / d); i * d <= hi[1]; i++) { const y = half(Y(i * d)); g.moveTo(0, y); g.lineTo(W, y); }
      g.lineWidth = 1; g.strokeStyle = coarse ? c.coarse : c.fine; g.stroke();
    }
  }
  g.lineWidth = 1.2;
  g.strokeStyle = c.x; g.beginPath(); g.moveTo(0, half(Y(0))); g.lineTo(W, half(Y(0))); g.stroke();
  g.strokeStyle = c.y; g.beginPath(); g.moveTo(half(X(0)), 0); g.lineTo(half(X(0)), G); g.stroke();
  if (showPaper) drawPaper(g, c);
  const view = [lo[0], lo[1], hi[0], hi[1]], byLayer = {}, hatched = [];
  for (const e of doc.values()) {
    if (!meets(e.box, view)) continue;
    if (e.type === 'hatch') { hatched.push(e); continue; }
    for (const q of e.pc) (byLayer[q.layer] = byLayer[q.layer] || { pc: [], marks: [] }).pc.push(q);
    for (const m of e.marks) (byLayer[m.layer] = byLayer[m.layer] || { pc: [], marks: [] }).marks.push(m);
  }
  for (const e of hatched) {
    const y = (st.byName || {})[e.layer];
    if (y && !y.visible) continue;
    g.strokeStyle = ink(y ? y.color : 8); g.lineWidth = 0.8; g.globalAlpha = y && y.locked ? 0.4 : 0.8; marks(g, e.marks); g.globalAlpha = 1;
  }
  for (const y of st.layers) {
    const L = byLayer[y.name];
    if (!L || !y.visible) continue;
    g.globalAlpha = y.locked ? 0.5 : 1;
    g.strokeStyle = g.fillStyle = ink(y.color);
    g.lineWidth = Math.min(4, Math.max(0.8, 0.5 + 2.6 * (y.width || 0.25)));
    g.setLineDash(DASH[y.linetype] || []);
    g.beginPath(); L.pc.forEach(q => trace(g, q)); g.stroke();
    g.setLineDash([]); g.lineWidth = 1.1;
    marks(g, L.marks, hatched.length > 0);
    g.globalAlpha = 1;
  }
  rulers(g, c, step * big, lo, hi);
}

const meets = (a, b) => a[0] <= b[2] && a[2] >= b[0] && a[1] <= b[3] && a[3] >= b[1];
function trace(g, q) {
  if (q.r === 0) { g.moveTo(X(q.a[0]), Y(q.a[1])); g.lineTo(X(q.b[0]), Y(q.b[1])); return; }
  arcPath(g, q.c, q.r, q.a0, q.sw);
}
function arcPath(g, c, r, a0, sw) {
  const s = a0 * RAD;
  g.moveTo(X(c[0] + r * Math.cos(s)), Y(c[1] + r * Math.sin(s)));
  if (Math.abs(sw) >= 360) g.arc(X(c[0]), Y(c[1]), r * v.s, -s, -s - 2 * Math.PI, true);
  else g.arc(X(c[0]), Y(c[1]), r * v.s, -s, -s - sw * RAD, sw > 0);
}
function marks(g, M, onHatch) {
  g.beginPath();
  for (const m of M) {
    if (m.k === 'l') m.p.forEach((p, i) => i ? g.lineTo(X(p[0]), Y(p[1])) : g.moveTo(X(p[0]), Y(p[1])));
    else if (m.k === 'c') arcPath(g, m.c, m.r, 0, 360);
    else if (m.k === 'a') arcPath(g, m.c, m.r, m.a0, m.sw);
  }
  g.stroke();
  for (const m of M) {
    if (m.k !== 't') continue;
    const px = m.h * CAP * v.s;
    g.save(); g.translate(X(m.p[0]), Y(m.p[1])); g.rotate(-m.a * RAD);
    if (px < 3) { g.globalAlpha *= 0.5; g.fillRect(0, -m.h * v.s, m.w * v.s, m.h * v.s); }
    else {
      if (onHatch) { const c = g.fillStyle, e = m.h * v.s / 4; g.fillStyle = theme().sheet; g.fillRect(-e, -m.h * v.s - e, m.w * v.s + 2 * e, m.h * v.s + 2 * e); g.fillStyle = c; }
      g.font = px + 'px Arial'; g.textAlign = 'left'; g.textBaseline = 'alphabetic'; g.fillText(m.s, 0, 0);
    }
    g.restore();
  }
}

function rulers(g, c, step, lo, hi) {
  g.fillStyle = c.ruler; g.fillRect(0, 0, W, RULER); g.fillRect(0, 0, RULER, G);
  g.strokeStyle = g.fillStyle = c.tick; g.lineWidth = 1; g.font = '10px "Segoe UI", Arial'; g.textBaseline = 'middle';
  let d = step;
  while (d * v.s < 55) d *= 2;
  const digits = Math.max(0, -Math.floor(Math.log10(d) + 1e-9));
  g.beginPath(); g.textAlign = 'left';
  for (let i = Math.ceil(lo[0] / d * 5); i * d / 5 <= hi[0]; i++) {
    const x = Math.round(X(i * d / 5)) + 0.5, main = i % 5 === 0;
    if (x < RULER) continue;
    g.moveTo(x, RULER); g.lineTo(x, RULER - (main ? 9 : 4));
    if (main) g.fillText(num(i / 5 * d, digits), x + 3, 8);
  }
  for (let i = Math.ceil(lo[1] / d * 5); i * d / 5 <= hi[1]; i++) {
    const y = Math.round(Y(i * d / 5)) + 0.5, main = i % 5 === 0;
    if (y < RULER) continue;
    g.moveTo(RULER, y); g.lineTo(RULER - (main ? 9 : 4), y);
    if (main) { g.save(); g.translate(8, y - 3); g.rotate(-Math.PI / 2); g.fillText(num(i / 5 * d, digits), 0, 0); g.restore(); }
  }
  g.stroke();
  g.fillStyle = c.ruler; g.fillRect(0, 0, RULER, RULER);
}

// ---------------------------------------------------------------- finding points and entities
const onArc = (q, a) => Math.abs(q.sw) >= 360 || (q.sw > 0 ? mod(a - q.a0, 360) <= q.sw + 1e-9 : mod(q.a0 - a, 360) <= -q.sw + 1e-9);
const angleOf = (c, p) => Math.atan2(p[1] - c[1], p[0] - c[0]) / RAD;
function nearestOn(q, p) {                // the point of a piece nearest to p
  if (q.r === 0) {
    const d = [q.b[0] - q.a[0], q.b[1] - q.a[1]], L = d[0] * d[0] + d[1] * d[1];
    const s = Math.min(1, Math.max(0, ((p[0] - q.a[0]) * d[0] + (p[1] - q.a[1]) * d[1]) / L));
    return [q.a[0] + s * d[0], q.a[1] + s * d[1]];
  }
  const D = dist(p, q.c);
  if (D > 1e-12 && onArc(q, angleOf(q.c, p))) return [q.c[0] + q.r * (p[0] - q.c[0]) / D, q.c[1] + q.r * (p[1] - q.c[1]) / D];
  return dist(p, q.a) < dist(p, q.b) ? q.a : q.b;
}
function markDistance(m, p) {
  if (m.k === 't') { const q = turned([p[0] - m.p[0], p[1] - m.p[1]], -m.a); return Math.hypot(Math.max(-q[0], 0, q[0] - m.w), Math.max(-q[1], 0, q[1] - m.h)); }
  if (m.k === 'l') { let d = Infinity; for (let i = 1; i < m.p.length; i++) if (dist(m.p[i - 1], m.p[i]) > 0) d = Math.min(d, dist(p, nearestOn({ a: m.p[i - 1], b: m.p[i], r: 0 }, p))); return d; }
  const q = { c: m.c, r: m.r, a0: m.a0 || 0, sw: m.sw || 360 };
  q.a = [q.c[0] + q.r * Math.cos(q.a0 * RAD), q.c[1] + q.r * Math.sin(q.a0 * RAD)]; q.b = q.a;
  return dist(p, nearestOn(q, p));
}
const around = (b, p, d) => b[0] <= p[0] + d && b[2] >= p[0] - d && b[1] <= p[1] + d && b[3] >= p[1] - d;
function under(p, tol) {                  // the entity at a point, the last drawn of those equally near
  let best = null, least = tol, hatch = null;     // a hatch only when nothing else is there: its lines end on the outline
  for (const e of doc.values()) {
    if (!visible(e.layer) || !around(e.box, p, tol)) continue;
    let d = Infinity;
    if (e.type === 'hatch') { if (e.marks.some(m => markDistance(m, p) <= tol)) hatch = e; continue; }
    for (const q of e.pc) if (around(q.box, p, tol)) d = Math.min(d, dist(p, nearestOn(q, p)));
    for (const m of e.marks) d = Math.min(d, markDistance(m, p));
    if (d <= least + 1e-9) { least = Math.min(d, least); best = e; }
  }
  return best || hatch;
}
function crossings(p, q) {                // the points two pieces share
  const out = [], keep = x => { if (on(p, x) && on(q, x)) out.push(x); };
  const on = (z, x) => z.r > 0 ? onArc(z, angleOf(z.c, x)) : dist(nearestOn(z, x), x) <= 1e-7;
  if (p.r === 0 && q.r === 0) {
    const a = [p.b[0] - p.a[0], p.b[1] - p.a[1]], b = [q.b[0] - q.a[0], q.b[1] - q.a[1]], det = a[0] * b[1] - a[1] * b[0];
    if (Math.abs(det) <= 1e-12 * Math.hypot(...a) * Math.hypot(...b)) return out;
    const s = ((q.a[0] - p.a[0]) * b[1] - (q.a[1] - p.a[1]) * b[0]) / det;
    keep([p.a[0] + s * a[0], p.a[1] + s * a[1]]);
  } else if (p.r === 0 || q.r === 0) {
    const l = p.r === 0 ? p : q, c = p.r === 0 ? q : p, L = dist(l.a, l.b), u = [(l.b[0] - l.a[0]) / L, (l.b[1] - l.a[1]) / L];
    const s = (c.c[0] - l.a[0]) * u[0] + (c.c[1] - l.a[1]) * u[1], f = [l.a[0] + s * u[0], l.a[1] + s * u[1]], h = c.r * c.r - Math.pow(dist(f, c.c), 2);
    if (h < -1e-9 * c.r) return out;
    const w = Math.sqrt(Math.max(h, 0));
    keep([f[0] + w * u[0], f[1] + w * u[1]]); if (w > 1e-9) keep([f[0] - w * u[0], f[1] - w * u[1]]);
  } else {
    const D = dist(p.c, q.c);
    if (D < 1e-12 || D > p.r + q.r + 1e-9 || D < Math.abs(p.r - q.r) - 1e-9) return out;
    const a = (D * D + p.r * p.r - q.r * q.r) / (2 * D), w = Math.sqrt(Math.max(p.r * p.r - a * a, 0)), u = [(q.c[0] - p.c[0]) / D, (q.c[1] - p.c[1]) / D];
    const f = [p.c[0] + a * u[0], p.c[1] + a * u[1]];
    keep([f[0] - w * u[1], f[1] + w * u[0]]); if (w > 1e-9) keep([f[0] + w * u[1], f[1] - w * u[0]]);
  }
  return out;
}
function snapAt(p, modes) {               // the snap point near p under the rules of gbd.sketch.geom.snap
  const tol = SNAP / v.s, has = m => modes.includes(m), S = [], from = st.view.from;
  const add = (type, q) => { const d = dist(p, q); if (d <= tol) S.push({ type, p: q, d }); };
  if (!modes.length) return null;
  const near = [];
  for (const e of doc.values()) {
    if (!visible(e.layer)) continue;
    if (e.type === 'point' && has('endpoint') && e.marks.length) add('endpoint', [(e.box[0] + e.box[2]) / 2, (e.box[1] + e.box[3]) / 2]);
    for (const q of e.pc) {
      if (q.r > 0 && has('centre')) add('centre', q.c);
      if (around(q.box, p, tol)) near.push(q);
    }
  }
  for (const q of near) {
    const full = q.r > 0 && Math.abs(q.sw) >= 360;
    if (has('endpoint') && !full) { add('endpoint', q.a); add('endpoint', q.b); }
    if (has('midpoint') && !full) add('midpoint', q.r === 0 ? [(q.a[0] + q.b[0]) / 2, (q.a[1] + q.b[1]) / 2] : [q.c[0] + q.r * Math.cos((q.a0 + q.sw / 2) * RAD), q.c[1] + q.r * Math.sin((q.a0 + q.sw / 2) * RAD)]);
    if (q.r > 0 && has('quadrant')) [[1, 0], [0, 1], [-1, 0], [0, -1]].forEach((d, k) => { if (onArc(q, 90 * k)) add('quadrant', [q.c[0] + q.r * d[0], q.c[1] + q.r * d[1]]); });
    if (from && has('perpendicular')) {
      if (q.r === 0) {
        const L = dist(q.a, q.b), u = [(q.b[0] - q.a[0]) / L, (q.b[1] - q.a[1]) / L], s = (from[0] - q.a[0]) * u[0] + (from[1] - q.a[1]) * u[1];
        if (s >= -1e-9 && s <= L + 1e-9) add('perpendicular', [q.a[0] + s * u[0], q.a[1] + s * u[1]]);
      } else if (dist(from, q.c) > 1e-9) {
        const a = angleOf(q.c, from);
        for (const b of [a, a + 180]) if (onArc(q, b)) add('perpendicular', [q.c[0] + q.r * Math.cos(b * RAD), q.c[1] + q.r * Math.sin(b * RAD)]);
      }
    }
    if (from && q.r > 0 && has('tangent') && dist(from, q.c) > q.r + 1e-9) {
      const a = angleOf(q.c, from), w = Math.acos(q.r / dist(from, q.c)) / RAD;
      for (const b of [a + w, a - w]) if (onArc(q, b)) add('tangent', [q.c[0] + q.r * Math.cos(b * RAD), q.c[1] + q.r * Math.sin(b * RAD)]);
    }
  }
  if (has('intersection') && near.length < 80) for (let i = 0; i < near.length; i++) for (let j = 0; j < i; j++) crossings(near[i], near[j]).forEach(q => add('intersection', q));
  if (['polyline', 'line', 'curve'].includes(st.view.tool)) st.view.pts.slice(0, -1).forEach(q => add('endpoint', q));   // what is being drawn
  if (S.length) {
    const least = Math.min(...S.map(s => s.d));
    return S.filter(s => s.d <= least + 1e-9).sort((a, b) => ORDER.indexOf(a.type) - ORDER.indexOf(b.type))[0];
  }
  if (has('nearest')) { let best = null; for (const q of near) { const x = nearestOn(q, p), d = dist(p, x); if (d <= tol && (!best || d < best.d)) best = { type: 'nearest', p: x, d }; } if (best) return best; }
  if (has('grid') && showGrid) { const g = gridStep()[0], q = [Math.round(p[0] / g) * g, Math.round(p[1] / g) * g]; if (dist(p, q) <= tol) return { type: 'grid', p: q.map(x => +x.toPrecision(12)), d: dist(p, q) }; }
  return null;
}
function find() {                         // what the cursor points at now
  snap = hover = null;
  if (!cur || (drag && drag.mode === 'pan')) return;
  let modes = st.modes;
  if (drag && (drag.mode === 'grip' || drag.mode === 'move')) modes = st.Snap ? st.allModes : [];
  snap = snapAt(cur, modes);
  if (['select', 'pick', 'both', 'place'].includes(st.wants) && !drag) {
    const onPlace = snap && !['grid', 'nearest'].includes(snap.type);
    if (!onPlace && (st.wants !== 'place' || st.tool === 'dim')) hover = under(cur, HIT / v.s);
  }
}
function target() {                       // the exact point a click would give
  let p = snap ? snap.p : cur;
  const o = st.view.ortho;
  if (o && (!snap || ['grid', 'nearest'].includes(snap.type))) p = Math.abs(p[1] - o[1]) > Math.abs(p[0] - o[0]) ? [o[0], p[1]] : [p[0], o[1]];
  return p;
}

// ---------------------------------------------------------------- what follows the cursor
function drawOver() {
  const g = go, c = theme();
  g.setTransform(dpr, 0, 0, dpr, 0, 0);
  g.clearRect(0, 0, W, G);
  g.save();
  g.beginPath(); g.rect(RULER, RULER, W, G); g.clip();
  const glow = (id, color, w) => { const e = doc.get(id); if (!e || !visible(e.layer)) return; g.strokeStyle = g.fillStyle = color; g.lineWidth = w; g.setLineDash([]); g.beginPath(); e.pc.forEach(q => trace(g, q)); g.stroke(); g.lineWidth = Math.min(w, 1.6); marks(g, e.marks); };
  st.sel.forEach(id => glow(id, c.sel, 2.6));
  st.picks.forEach(id => glow(id, c.hover, 2.6));
  if (hover && !drag) glow(hover.id, c.hover, 2.4);
  for (const k of st.ties) for (const p of list(k.at)) tieSign(g, k.type, X(p[0]), Y(p[1]), c);
  g.setLineDash([]);
  for (const [, x, y] of st.grips) { g.fillStyle = c.sel; g.strokeStyle = c.sheet; g.lineWidth = 1; g.fillRect(X(x) - 4, Y(y) - 4, 8, 8); g.strokeRect(X(x) - 4, Y(y) - 4, 8, 8); }
  if (cur) {
    g.strokeStyle = g.fillStyle = c.ghost; g.lineWidth = 1.3;
    if (drag && drag.mode === 'box') boxSign(g);
    else if (drag && drag.mode === 'move') ghosts(g, st.sel, moveBy());
    else if (drag && drag.mode === 'grip') gripGhost(g, target());
    else if (!hand) preview(g, target(), c);
    if (snap && !hand && (st.wants !== 'select' || drag)) snapSign(g, snap, c);
  }
  g.restore();
  pointerOnRulers(g, c);
  where();
}

function pointerOnRulers(g, c) {
  if (!cur) return;
  g.fillStyle = c.hover;
  g.fillRect(X(cur[0]) - 0.5, 0, 1.5, RULER); g.fillRect(0, Y(cur[1]) - 0.5, RULER, 1.5);
}
function where() {
  if (!cur) { $('where').textContent = ''; return; }
  const p = target(), f = st.view.from;
  let s = `X ${num(p[0], 3)}   Y ${num(p[1], 3)} mm`;
  if (f) s += `      ΔX ${num(p[0] - f[0], 3)}   ΔY ${num(p[1] - f[1], 3)}   L ${num(dist(p, f), 3)}   ∠ ${num(angleOf(f, p), 2)}°`;
  $('where').textContent = s;
}

function snapSign(g, s, c) {
  const x = X(s.p[0]), y = Y(s.p[1]), r = 6;
  if (s.type === 'grid') { g.strokeStyle = c.tick; g.lineWidth = 1.2; g.beginPath(); g.moveTo(x - 5, y); g.lineTo(x + 5, y); g.moveTo(x, y - 5); g.lineTo(x, y + 5); g.stroke(); return; }
  g.strokeStyle = c.snap; g.lineWidth = 2; g.setLineDash([]); g.beginPath();
  if (s.type === 'endpoint') g.rect(x - r, y - r, 2 * r, 2 * r);
  else if (s.type === 'midpoint') { g.moveTo(x, y - r); g.lineTo(x + r, y + r - 1); g.lineTo(x - r, y + r - 1); g.closePath(); }
  else if (s.type === 'centre') g.arc(x, y, r, 0, 7);
  else if (s.type === 'intersection') { g.moveTo(x - r, y - r); g.lineTo(x + r, y + r); g.moveTo(x + r, y - r); g.lineTo(x - r, y + r); }
  else if (s.type === 'quadrant') { g.moveTo(x, y - r - 1); g.lineTo(x + r + 1, y); g.lineTo(x, y + r + 1); g.lineTo(x - r - 1, y); g.closePath(); }
  else if (s.type === 'perpendicular') { g.moveTo(x - r, y - r); g.lineTo(x - r, y + r); g.lineTo(x + r, y + r); g.moveTo(x - r, y); g.lineTo(x, y); g.lineTo(x, y + r); }
  else if (s.type === 'tangent') { g.arc(x, y + 1, r - 1, 0, 7); g.moveTo(x - r - 1, y - r + 1); g.lineTo(x + r + 1, y - r + 1); }
  else { g.moveTo(x - r, y - r); g.lineTo(x + r, y - r); g.lineTo(x - r, y + r); g.lineTo(x + r, y + r); g.closePath(); }
  g.stroke();
  label(g, t('snap_' + s.type), x + 12, y - 14, c.snap, c);
}
function label(g, s, x, y, color, c) {
  g.font = '11.5px "Segoe UI", Arial'; g.textAlign = 'left'; g.textBaseline = 'middle';
  const w = g.measureText(s).width + 10;
  x = Math.min(x, W - w - 2); y = Math.max(y, RULER + 10);
  g.globalAlpha = 0.88; g.fillStyle = c.sheet; g.fillRect(x, y - 9, w, 18); g.globalAlpha = 1;
  g.fillStyle = color; g.fillText(s, x + 5, y);
}
const SIGN = { horizontal: 'H', vertical: 'V', parallel: '∥', perpendicular: '⊥', tangent: 'T', equal: '=', concentric: '◎', fixed: '⚓', on: '⊙', coincident: '•' };
function tieSign(g, type, x, y, c) {
  g.font = 'bold 11px "Segoe UI", Arial'; g.textAlign = 'center'; g.textBaseline = 'middle';
  if (type === 'coincident') { g.strokeStyle = c.snap; g.lineWidth = 1.5; g.setLineDash([]); g.beginPath(); g.arc(x, y, 7, 0, 7); g.stroke(); return; }
  g.fillStyle = c.sheet; g.fillRect(x + 6, y + 5, 14, 14); g.strokeStyle = c.snap; g.lineWidth = 1; g.setLineDash([]); g.strokeRect(x + 6.5, y + 5.5, 13, 13);
  g.fillStyle = c.snap; g.fillText(SIGN[type] || '?', x + 13, y + 12.5);
}

function path(g, pts, closed) { g.beginPath(); pts.forEach((p, i) => i ? g.lineTo(X(p[0]), Y(p[1])) : g.moveTo(X(p[0]), Y(p[1]))); if (closed) g.closePath(); g.stroke(); }
function circle(g, c, r) { g.beginPath(); g.arc(X(c[0]), Y(c[1]), r * v.s, 0, 2 * Math.PI); g.stroke(); }
function through(a, b, c) {               // centre and radius of the circle through three points
  const p = [b[0] - a[0], b[1] - a[1]], q = [c[0] - a[0], c[1] - a[1]], det = 2 * (p[0] * q[1] - p[1] * q[0]);
  if (Math.abs(det) < 1e-9) return null;
  const P = p[0] * p[0] + p[1] * p[1], Q = q[0] * q[0] + q[1] * q[1], x = [(q[1] * P - p[1] * Q) / det, (p[0] * Q - q[0] * P) / det];
  return { c: [a[0] + x[0], a[1] + x[1]], r: Math.hypot(...x), left: det > 0 };
}
function smooth(q) {                      // a cubic spline over the chords, as gbd.sketch.shape makes it (shown with straight ends)
  if (q.length < 3) return q;
  const n = q.length, s = [0]; for (let i = 1; i < n; i++) s.push(s[i - 1] + Math.max(dist(q[i], q[i - 1]), 1e-9));
  const out = [], M = [0, 1].map(k => { const a = [], b = [], c = [], d = [];
    for (let i = 0; i < n; i++) { if (i === 0 || i === n - 1) { a.push(0); b.push(1); c.push(0); d.push(0); continue; }
      const h = s[i] - s[i - 1], j = s[i + 1] - s[i]; a.push(h); b.push(2 * (h + j)); c.push(j); d.push(6 * ((q[i + 1][k] - q[i][k]) / j - (q[i][k] - q[i - 1][k]) / h)); }
    for (let i = 1; i < n; i++) { const w = a[i] / b[i - 1]; b[i] -= w * c[i - 1]; d[i] -= w * d[i - 1]; }
    const m = Array(n).fill(0); for (let i = n - 1; i >= 0; i--) m[i] = (d[i] - (i < n - 1 ? c[i] * m[i + 1] : 0)) / b[i]; return m; });
  for (let i = 1; i < n; i++) for (let k = i === 1 ? 0 : 1; k <= 12; k++) { const h = s[i] - s[i - 1], A = 1 - k / 12, B = k / 12;
    out.push([0, 1].map(j => A * q[i - 1][j] + B * q[i][j] + ((A * A * A - A) * M[j][i - 1] + (B * B * B - B) * M[j][i]) * h * h / 6)); }
  return out;
}
function ghosts(g, ids, m) {              // entities moved, turned, mirrored: m maps a point
  const few = ids.slice(0, 400);
  g.save(); g.globalAlpha = 0.75;
  g.beginPath();
  for (const id of few) { const e = doc.get(id); if (!e) continue;
    for (const q of e.pc) {
      if (q.r === 0) { const a = m(q.a), b = m(q.b); g.moveTo(X(a[0]), Y(a[1])); g.lineTo(X(b[0]), Y(b[1])); continue; }
      const n = Math.max(6, Math.ceil(Math.abs(q.sw) / 8));
      for (let i = 0; i <= n; i++) { const w = (q.a0 + q.sw * i / n) * RAD, p = m([q.c[0] + q.r * Math.cos(w), q.c[1] + q.r * Math.sin(w)]); i ? g.lineTo(X(p[0]), Y(p[1])) : g.moveTo(X(p[0]), Y(p[1])); }
    }
    for (const k of e.marks) if (k.k === 'l') k.p.forEach((p, i) => { p = m(p); i ? g.lineTo(X(p[0]), Y(p[1])) : g.moveTo(X(p[0]), Y(p[1])); });
      else if (k.k === 't') { const c = corners(k, 0); [...c, c[0]].forEach((o, i) => { const p = m(o); i ? g.lineTo(X(p[0]), Y(p[1])) : g.moveTo(X(p[0]), Y(p[1])); }); }
  }
  g.stroke(); g.restore();
}
function moveBy() { const p = target(), d = [p[0] - drag.from[0], p[1] - drag.from[1]]; return q => [q[0] + d[0], q[1] + d[1]]; }
function gripGhost(g, p) {
  const e = doc.get(drag.id), k = drag.n;
  g.setLineDash([5, 4]);
  if (!e) return;
  if (e.type === 'circle') { const q = e.pc[0]; k === 1 ? circle(g, p, q.r) : circle(g, q.c, dist(q.c, p)); }
  else if (e.type === 'line') path(g, [k === 1 ? e.pc[0].b : e.pc[0].a, p]);
  else if (e.type === 'polyline') e.pc.forEach(q => { if (dist(q.a, drag.from) < 1e-9) path(g, [p, q.b]); if (dist(q.b, drag.from) < 1e-9) path(g, [q.a, p]); });
  else ghosts(g, [drag.id], q => [q[0] + p[0] - drag.from[0], q[1] + p[1] - drag.from[1]]);
  g.setLineDash([]);
  tip(g, `${short(p[0], 3)} ; ${short(p[1], 3)}`);
}
function boxSign(g) {
  const a = drag.from, crossing = cur[0] < a[0], x = X(a[0]), y = Y(a[1]), w = X(cur[0]) - x, h = Y(cur[1]) - y;
  g.fillStyle = crossing ? 'rgba(79,214,107,.16)' : 'rgba(74,168,255,.16)'; g.fillRect(x, y, w, h);
  g.strokeStyle = crossing ? '#4fd66b' : '#4aa8ff'; g.setLineDash(crossing ? [6, 4] : []); g.strokeRect(x, y, w, h); g.setLineDash([]);
}
function tip(g, s) { label(g, s, X(cur[0]) + 16, Y(cur[1]) + 22, theme().ghost, theme()); }

function bulge(a, b, way, via) {          // the bulge of the arc from a to b, as gbd.sketch.bulgeTo; null when there is none
  const half = mod((via ? angleOf(via, b) - angleOf(a, via) : angleOf(a, b) - way) + 180, 360) - 180;
  return Math.abs(Math.abs(half) - 180) < 1 ? null : Math.tan(half / 2 * RAD);
}
function bent(g, pts, B) {                // a polyline with its arcs
  g.beginPath();
  for (let i = 1; i < pts.length; i++) {
    const a = pts[i - 1], b = pts[i], k = B[i - 1] || 0, d = [b[0] - a[0], b[1] - a[1]];
    if (Math.abs(k) < 1e-9) { g.moveTo(X(a[0]), Y(a[1])); g.lineTo(X(b[0]), Y(b[1])); continue; }
    const f = (1 - k * k) / (4 * k), q = [(a[0] + b[0]) / 2 - d[1] * f, (a[1] + b[1]) / 2 + d[0] * f];
    arcPath(g, q, dist(a, q), angleOf(q, a), 4 * Math.atan(k) / RAD);
  }
  g.stroke();
}
const needsVia = w => !w.via && (w.how === 'three' || w.way === null);
function nextPiece(w, p) {                // the next piece of a polyline to p: its bulge and the way it ends in; null for none
  const a = w.pts[w.pts.length - 1], b = w.how === 'line' ? 0 : bulge(a, p, w.way, w.via);
  return b === null ? null : { b, way: angleOf(a, p) + 2 * Math.atan(b) / RAD };
}
function preview(g, p, c) {
  const w = st.view, q = w.pts, n = q.length, last = q[n - 1];
  const polar = () => { if (last) tip(g, `${short(dist(last, p), 3)} mm  ∠ ${short(angleOf(last, p), 2)}°`); };
  if (w.base) { dimension(g, w.base, p, w.h); return; }
  switch (w.tool) {
    case 'line': if (n) { path(g, [last, p]); polar(); } break;
    case 'polyline':
      if (!n) break;
      bent(g, q, w.bulges);
      if (w.how !== 'line' && needsVia(w)) { g.setLineDash([4, 4]); path(g, [last, p]); g.setLineDash([]); }
      else if (dist(last, p) > 1e-9) { const k = nextPiece(w, p); if (k) { bent(g, [last, p], [k.b]); if (k.b) tip(g, `R ${short(dist(last, p) * (1 + k.b * k.b) / (4 * Math.abs(k.b)), 3)} mm`); else polar(); } }
      break;
    case 'array_rect': {
      const m = list(w.grid), d = n ? [p[0] - last[0] || m[2], p[1] - last[1] || m[3]] : [m[2], m[3]];
      if (n) { g.setLineDash([4, 4]); path(g, [last, p]); g.setLineDash([]); tip(g, `ΔX ${short(d[0], 3)}   ΔY ${short(d[1], 3)} mm`); }
      for (let k = 1; k < Math.min(m[0] * m[1], 200); k++) ghosts(g, st.sel, z => [z[0] + (k % m[0]) * d[0], z[1] + Math.floor(k / m[0]) * d[1]]);
      break; }
    case 'array_polar': {
      const m = list(w.polar), turn = m[1] / (m[0] - (Math.abs(m[1]) < 360 ? 1 : 0)), b = st.sel.map(id => doc.get(id)).filter(Boolean).reduce((s, e) => join(s, e.box), [Infinity, Infinity, -Infinity, -Infinity]), mid = [(b[0] + b[2]) / 2, (b[1] + b[3]) / 2];
      g.setLineDash([4, 4]); circle(g, p, dist(p, mid)); g.setLineDash([]);
      for (let k = 1; k < Math.min(m[0], 200); k++) {
        const a = k * turn, r = turned([mid[0] - p[0], mid[1] - p[1]], a);
        ghosts(g, st.sel, m[2] ? z => { const q = turned([z[0] - p[0], z[1] - p[1]], a); return [p[0] + q[0], p[1] + q[1]]; } : z => [z[0] + p[0] + r[0] - mid[0], z[1] + p[1] + r[1] - mid[1]]);
      }
      break; }
    case 'leader': case 'info': if (n && st.wants !== 'text') { path(g, [...q, p]); polar(); } else if (n) path(g, q); break;
    case 'curve': if (n) path(g, smooth([...q, p])); break;
    case 'rectangle': if (n) { path(g, [q[0], [p[0], q[0][1]], p, [q[0][0], p[1]]], true); tip(g, `${short(Math.abs(p[0] - q[0][0]), 3)} × ${short(Math.abs(p[1] - q[0][1]), 3)} mm`); } break;
    case 'polygon': if (n) { const r = dist(q[0], p), a = angleOf(q[0], p); path(g, Array.from({ length: w.sides }, (_, k) => [q[0][0] + r * Math.cos((a + 360 * k / w.sides) * RAD), q[0][1] + r * Math.sin((a + 360 * k / w.sides) * RAD)]), true); tip(g, `R ${short(r, 3)} mm`); } break;
    case 'circle':
      if (w.how === 'three') { const k = n === 2 && through(q[0], q[1], p); if (k) circle(g, k.c, k.r); else if (n) path(g, [...q, p]); }
      else if (n) { circle(g, q[0], dist(q[0], p)); g.setLineDash([4, 4]); path(g, [q[0], p]); g.setLineDash([]); tip(g, `R ${short(dist(q[0], p), 3)}   Ø ${short(2 * dist(q[0], p), 3)} mm`); }
      break;
    case 'arc':
      if (w.how === 'three') { const k = n === 2 && through(q[0], q[1], p);
        if (k) { let a = angleOf(k.c, q[0]), b = angleOf(k.c, p); if (!k.left) [a, b] = [b, a]; g.beginPath(); arcPath(g, k.c, k.r, a, mod(b - a, 360)); g.stroke(); tip(g, `R ${short(k.r, 3)} mm`); } else if (n) path(g, [...q, p]); }
      else if (n === 2) { const a = angleOf(q[0], q[1]); g.beginPath(); arcPath(g, q[0], dist(q[0], q[1]), a, mod(angleOf(q[0], p) - a, 360) || 360); g.stroke(); tip(g, `∠ ${short(mod(angleOf(q[0], p) - a, 360), 2)}°`); }
      else if (n) { path(g, [q[0], p]); polar(); }
      break;
    case 'move': case 'copy': if (n) { g.setLineDash([4, 4]); path(g, [last, p]); g.setLineDash([]); ghosts(g, st.sel, z => [z[0] + p[0] - last[0], z[1] + p[1] - last[1]]); polar(); } break;
    case 'rotate': if (n) { const a = angleOf(q[0], p) * RAD, C = Math.cos(a), S = Math.sin(a); path(g, [q[0], p]); ghosts(g, st.sel, z => [q[0][0] + C * (z[0] - q[0][0]) - S * (z[1] - q[0][1]), q[0][1] + S * (z[0] - q[0][0]) + C * (z[1] - q[0][1])]); tip(g, `∠ ${short(a / RAD, 2)}°`); } break;
    case 'mirror': if (n && dist(q[0], p) > 1e-9) { const L = dist(q[0], p), u = [(p[0] - q[0][0]) / L, (p[1] - q[0][1]) / L]; g.setLineDash([18, 4, 4, 4]); path(g, [q[0], p]); g.setLineDash([]); ghosts(g, st.sel, z => { const s = 2 * ((z[0] - q[0][0]) * u[0] + (z[1] - q[0][1]) * u[1]); return [2 * q[0][0] + s * u[0] - z[0], 2 * q[0][1] + s * u[1] - z[1]]; }); } break;
    case 'gdt': case 'datum': if (n) { path(g, [last, p]); } break;
    case 'dim': case 'dim_linear': case 'dim_aligned': if (n) { path(g, [last, p]); polar(); } break;
  }
}
function facing(p, at) {                  // as gbd.sketch.Desk.facing
  const lo = [0, 1].map(k => Math.min(p[0][k], p[1][k])), hi = [0, 1].map(k => Math.max(p[0][k], p[1][k]));
  const out = [0, 1].map(k => Math.max(lo[k] - at[k], at[k] - hi[k], 0)), flat = [0, 1].map(k => hi[k] - lo[k] <= 1e-9);
  if (flat[0] || (!flat[1] && out[0] > out[1])) return ['linear', 90];
  return !flat[0] && !flat[1] && !out[0] && !out[1] ? ['aligned', 0] : ['linear', 0];
}
function dimension(g, b, at, h) {         // the dimension that waits for its place
  const p = b.p, text = (s, q) => { g.font = Math.max(11, h * CAP * v.s) + 'px Arial'; g.textAlign = 'center'; g.textBaseline = 'bottom'; g.fillText(s, X(q[0]), Y(q[1]) - 3); };
  if (b.kind === 'angle') {
    const r = dist(p[0], at); let a = angleOf(p[0], p[1]), w = mod(angleOf(p[0], p[2]) - a, 360);
    if (mod(angleOf(p[0], at) - a, 360) > w) { a += w; w = 360 - w; }
    g.beginPath(); arcPath(g, p[0], r, a, w); g.stroke();
    for (const k of [a, a + w]) path(g, [p[0], [p[0][0] + r * Math.cos(k * RAD), p[0][1] + r * Math.sin(k * RAD)]]);
    text(short(w, 2) + '°', at); return;
  }
  if (b.kind === 'radius' || b.kind === 'diameter') {
    const r = dist(p[0], p[1]), D = dist(p[0], at) || 1, u = [(at[0] - p[0][0]) / D, (at[1] - p[0][1]) / D], back = b.arc && b.kind === 'radius' && !onArc({ a0: b.arc[0], sw: b.arc[1] }, angleOf(p[0], at)) && onArc({ a0: b.arc[0], sw: b.arc[1] }, angleOf(p[0], at) + 180) ? -1 : 1, rim = [p[0][0] + back * r * u[0], p[0][1] + back * r * u[1]];
    path(g, b.kind === 'radius' ? [rim, at] : [[p[0][0] - r * u[0], p[0][1] - r * u[1]], D > r ? at : rim]);
    text((b.kind === 'radius' ? 'R' : 'Ø') + short(b.kind === 'radius' ? r : 2 * r, 3), at); return;
  }
  let kind = b.kind, dir = b.dir;
  if (kind === 'auto') [kind, dir] = facing(p, at); else if (kind === 'linear') dir = facing(p, at)[1];
  const a = kind === 'aligned' ? angleOf(p[0], p[1]) * RAD : dir * RAD, u = [Math.cos(a), Math.sin(a)], m = [-u[1], u[0]];
  const q = p.map(z => { const o = (at[0] - z[0]) * m[0] + (at[1] - z[1]) * m[1]; return [z[0] + o * m[0], z[1] + o * m[1]]; });
  path(g, [p[0], q[0], q[1], p[1]]);
  g.save(); g.translate(X(at[0]), Y(at[1])); let r = mod(angleOf(q[0], q[1]) + 90, 180) - 90; if (r <= -90 + 1e-9) r = 90; g.rotate(-r * RAD);
  g.font = Math.max(11, h * CAP * v.s) + 'px Arial'; g.textAlign = 'center'; g.textBaseline = 'bottom'; g.fillText(short(dist(q[0], q[1]), 3), 0, -3); g.restore();
}

// ---------------------------------------------------------------- mouse
function place(e) { const r = over.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; }
function clickInfo(e) { return { at: cur, type: snap ? snap.type : '', hit: hover ? hover.id : 0, tol: HIT / v.s, grid: showGrid ? gridStep()[0] : 0, add: !!e && (e.ctrlKey || e.shiftKey) }; }

over.addEventListener('pointerdown', e => {
  const [x, y] = place(e);
  over.focus(); closeFloats();
  try { over.setPointerCapture(e.pointerId); } catch (x) { /* no real pointer */ }
  cur = world(x, y); find();
  if (e.button === 1 || (e.button === 0 && hand)) {
    if (e.button === 1 && e.timeStamp - lastDown.t < 400 && lastDown.b === 1) { fit(); }
    drag = { mode: 'pan', x, y, vx: v.x, vy: v.y }; over.classList.add('pan');
  } else if (e.button === 0) {
    const again = e.timeStamp - lastDown.t < 400 && lastDown.b === 0 && Math.hypot(x - lastDown.x, y - lastDown.y) < 5;
    if (again && ['line', 'polyline', 'curve'].includes(st.tool)) send({ op: 'enter' });
    else if (again && st.wants === 'select' && hover && !st.view.pts.length && doubled(hover, x, y)) { /* the editor is open */ }
    else if (st.wants === 'select') {
      const g = st.grips.find(k => Math.hypot(X(k[1]) - x, Y(k[2]) - y) <= 7);
      if (g) drag = { mode: 'grip', id: g[0], n: g[3], from: [g[1], g[2]], x, y };
      else if (hover && st.tool === 'select' && st.sel.includes(hover.id) && !e.ctrlKey && !e.shiftKey) drag = { mode: 'grab', from: (snapAt(cur, st.Snap ? st.allModes : []) || { p: cur }).p, x, y };
      else if (hover) send({ op: 'click', p: cur, ...clickInfo(e), type: '' });
      else drag = { mode: 'box', from: cur, x, y };
    } else {
      const p = target();
      send({ op: 'click', p, ...clickInfo(e) });
      if (st.wants === 'point' && ['line', 'polyline', 'curve'].includes(st.tool)) nextStarts(p);
    }
  }
  lastDown = { t: e.timeStamp, x, y, b: e.button };
  later();
});
function nextStarts(p) {                  // the next line starts at once, before MATLAB has answered
  const w = st.view;
  if (st.tool === 'polyline' && w.pts.length) {
    if (w.how !== 'line' && needsVia(w)) { w.via = p; return; }
    const k = nextPiece(w, p);
    if (!k) return;
    w.bulges = [...w.bulges, k.b]; w.way = k.way; w.via = null;
  }
  w.pts = [...w.pts, p]; w.from = p;
  if (st.Ortho && !(st.tool === 'polyline' && w.how !== 'line')) w.ortho = p;
}
over.addEventListener('pointermove', e => {
  const [x, y] = place(e);
  if (drag && drag.mode === 'pan') { v.x = drag.vx - (x - drag.x) / v.s; v.y = drag.vy + (y - drag.y) / v.s; fitted = null; cur = world(x, y); drawBase(); later(); return; }
  cur = world(x, y);
  if (drag && drag.mode === 'grab' && Math.hypot(x - drag.x, y - drag.y) > 4) drag.mode = 'move';
  find(); later();
});
over.addEventListener('pointerup', e => {
  const d = drag, [x, y] = place(e);
  drag = drag && ['pan', 'grab'].includes(drag.mode) ? null : drag;
  over.classList.toggle('pan', hand);
  if (!d) return;
  const moved = Math.hypot(x - d.x, y - d.y) > 4;
  if (d.mode === 'box') send(moved ? { op: 'box', box: [d.from[0], cur[0], d.from[1], cur[1]], crossing: cur[0] < d.from[0], add: e.ctrlKey || e.shiftKey } : { op: 'click', p: cur, at: cur, type: '', hit: 0, tol: HIT / v.s, add: e.ctrlKey || e.shiftKey });
  else if (d.mode === 'move') { const p = target(); send({ op: 'shift', dx: p[0] - d.from[0], dy: p[1] - d.from[1], copy: e.ctrlKey }); }
  else if (d.mode === 'grip' && moved) send({ op: 'drag', id: d.id, n: d.n, p: target(), ...clickInfo(e) });
  else if (d.mode === 'grab') { find(); if (hover) send({ op: 'click', p: cur, ...clickInfo(e), type: '' }); }
  drag = null; later();
});
over.addEventListener('pointerleave', () => { if (!drag) { cur = snap = hover = null; later(); } });
over.addEventListener('contextmenu', e => { e.preventDefault(); send({ op: 'enter' }); });
over.addEventListener('wheel', e => {
  e.preventDefault();
  const [x, y] = place(e), step = e.deltaMode === 1 ? e.deltaY * 33 : e.deltaY;
  zoom(Math.exp(-Math.max(-240, Math.min(240, step)) * (e.ctrlKey ? 0.006 : 0.0018)), x, y);
}, { passive: false });
$('sheet').addEventListener('mousedown', e => { if (e.button === 1) e.preventDefault(); });

// a double click on a text or a dimension: its value in a field beside it
function doubled(e, x, y) {
  if (!['dim', 'text', 'leader'].includes(e.type)) return false;
  const box = $('edit'), f = st.fields.reduce((a, k) => { a[k.key] = k.value; return a; }, {});
  if (!st.sel.includes(e.id)) return false;
  box.textContent = '';
  const input = el('input'); input.type = 'text';
  input.value = e.type === 'dim' ? (f.text || f.measured) : f.text;
  box.append(el('p', '', t(e.type === 'dim' ? 'edit_dimension' : 'edit_text')), input);
  const row = el('div', 'do'), done = o => { box.classList.remove('on'); over.focus(); send(o); };
  const button = (key, main, o) => { const b = el('button', 'plain' + (main ? ' main' : ''), t(key)); b.title = t(key + '_tip'); b.onclick = () => done(o()); row.append(b); return b; };
  let first;
  if (e.type === 'dim') {
    first = button('drive', true, () => ({ op: 'dimension', id: e.id, how: 'drive', value: input.value }));
    button('retext', false, () => ({ op: 'dimension', id: e.id, how: 'text', value: input.value }));
    button('measured', false, () => ({ op: 'dimension', id: e.id, how: 'text', value: '' }));
  } else first = button('apply', true, () => ({ op: 'property', key: 'text', value: input.value }));
  input.onkeydown = k => { if (k.key === 'Enter') first.click(); if (k.key === 'Escape') { box.classList.remove('on'); over.focus(); } k.stopPropagation(); };
  box.append(row);
  box.style.left = Math.min(x + 10, W - 330) + 'px'; box.style.top = Math.min(y + 10, G - 110) + 'px';
  box.classList.add('on'); setTimeout(() => { input.focus(); input.select(); }, 0);
  return true;
}
function closeFloats() { ['edit', 'menu', 'help', 'words'].forEach(k => $(k).classList.remove('on')); words = []; wordAt = -1; }

// ---------------------------------------------------------------- keys and the command line
document.addEventListener('keydown', e => {
  const field = ['INPUT', 'SELECT', 'TEXTAREA'].includes(document.activeElement.tagName), mine = document.activeElement === line, ctrl = e.ctrlKey || e.metaKey;
  const stop = () => { e.preventDefault(); e.stopPropagation(); };
  lastDown.t = -1e9;                      // a key between two clicks: no double click
  if (e.key === 'F3') { stop(); send({ op: 'switch', name: 'Snap', on: !st.Snap }); return; }
  if (e.key === 'F8') { stop(); send({ op: 'switch', name: 'Ortho', on: !st.Ortho }); return; }
  if (e.key === 'F7') { stop(); toggleGrid(); return; }
  if (field && !mine) { if (e.key === 'Escape') { stop(); over.focus(); } return; }
  if (ctrl) {
    const k = e.key.toLowerCase();
    if (k === 'z' && !(mine && line.value)) { stop(); send({ op: 'tool', name: e.shiftKey ? 'redo' : 'undo' }); }
    else if (k === 'y') { stop(); send({ op: 'tool', name: 'redo' }); }
    else if (k === 'a' && !(mine && line.value)) { stop(); send({ op: 'everything' }); }
    else if (k === 's') { stop(); send({ op: 'tool', name: e.shiftKey ? 'saveas' : 'save' }); }
    else if (k === 'o') { stop(); send({ op: 'tool', name: 'open' }); }
    return;
  }
  if (e.key === 'Escape') {
    stop();
    if (document.querySelector('.float.on')) { closeFloats(); return; }
    if (line.value) { line.value = ''; return; }
    if (drag) { drag = null; later(); return; }
    send({ op: 'escape' });
  } else if (e.key === 'Enter') { stop(); enterLine(); }
  else if (e.key === 'Delete' && !line.value) { stop(); send({ op: 'delete' }); }
  else if (e.key === ' ' && !line.value && st.wants !== 'text') { stop(); send({ op: 'enter' }); }
  else if (mine && ['ArrowUp', 'ArrowDown'].includes(e.key)) { stop(); e.key === 'ArrowUp' ? step(-1) : step(1); }
  else if (mine && e.key === 'Tab' && words.length) { stop(); line.value = words[Math.max(wordAt, 0)].words[0]; suggest(); }
  else if (!mine && e.key.length === 1 && !e.altKey) line.focus();       // typing anywhere goes to the command line
});
function step(d) {
  if (words.length) { wordAt = mod(wordAt + d, words.length); showWords(); return; }
  if (!past.length) return;
  pastAt = Math.min(past.length, Math.max(0, pastAt + d)); line.value = past[pastAt] || '';
}
function enterLine() {
  let text = line.value;
  if (wordAt >= 0 && words[wordAt]) text = words[wordAt].words[0];
  if (text.trim() && st.wants !== 'text') { past.push(text); pastAt = past.length; }
  line.value = ''; closeFloats();
  send({ op: 'type', text, cursor: cur ? cur : [] });
}
const plain = s => s.toLocaleLowerCase('tr').replace(/ç/g, 'c').replace(/ğ/g, 'g').replace(/[ıi̇]/g, 'i').replace(/ö/g, 'o').replace(/ş/g, 's').replace(/ü/g, 'u');
function suggest() {
  const s = plain(line.value.trim());
  words = []; wordAt = -1;
  if (s && st.wants !== 'text' && !/^[@\d+\-.,;<]/.test(s)) words = list(setupData.commands).filter(c => list(c.words).some(w => plain(w).startsWith(s)) || plain(c.title).startsWith(s)).slice(0, 9);
  showWords();
}
function showWords() {
  const box = $('words'); box.textContent = '';
  words.forEach((c, k) => { const d = el('div', k === wordAt ? 'on' : ''); d.append(el('b', '', c.title), el('span', '', list(c.words).join(' · '))); d.onmousedown = e => { e.preventDefault(); line.value = ''; closeFloats(); send({ op: 'tool', name: c.id }); over.focus(); }; box.append(d); });
  box.classList.toggle('on', words.length > 0);
}
line.addEventListener('input', suggest);
line.addEventListener('blur', () => setTimeout(() => { if (document.activeElement !== line) $('words').classList.remove('on'); }, 150));

// ---------------------------------------------------------------- ribbon
const ICON = {                            // 20 x 20, class a the result, d dashed, f filled
  new: 'M5 2h7l4 4v12H5zM12 2v4h4', open: 'M2 16V4h5l2 2h8v3M2 16l3-7h14l-3 7z', save: 'M3 3h12l2 2v12H3zM6 3v5h7V3M6 17v-5h8v5', saveas: 'M3 3h11l3 3v4M3 3v14h6M6 3v4h6V3M11 17l1-3 5-5 2 2-5 5z',
  select: '<path class="f" d="M5 2l11 8-5 1 3 6-2.4 1-2.8-6L5 15z"/>', everything: '<path class="d" d="M2 2h16v16H2z"/><path class="a" d="M6 6h8v8H6z"/>', info: 'M2 13L13 2l5 5L7 18zM6 9l2 2M9 6l2 2M12 3l2 2', block: 'M3 7l7-4 7 4v7l-7 4-7-4zM3 7l7 4 7-4M10 11v7', insert: 'M3 9l5-3 5 3v5l-5 3-5-3zM3 9l5 3 5-3M8 12v5M16 2v7M13 6l3 3 3-3',
  line: '<path class="a" d="M3 17L17 3"/><circle cx="3" cy="17" r="1.4"/><circle cx="17" cy="3" r="1.4"/>', polyline: '<path class="a" d="M2 16l5-9 5 6 6-10"/><circle cx="7" cy="7" r="1.3"/><circle cx="12" cy="13" r="1.3"/>', rectangle: '<path class="a" d="M3 5h14v10H3z"/>', circle: '<circle class="a" cx="10" cy="10" r="7.5"/><path d="M10 10h.1"/>', arc: '<path class="a" d="M3 16C3 8 9 3 17 3"/><circle cx="3" cy="16" r="1.3"/><circle cx="17" cy="3" r="1.3"/>', polygon: '<path class="a" d="M10 2l7 4v8l-7 4-7-4V6z"/>', curve: '<path class="a" d="M2 14C5 2 9 4 10 10s5 8 8-4"/>', point: '<path class="a" d="M10 5v10M5 10h10"/>',
  trim: '<path d="M14 2v16"/><path class="a" d="M2 10h12"/><path class="d" d="M14 10h5"/>', extend: '<path d="M17 2v16"/><path class="a" d="M2 10h7"/><path class="d" d="M9 10h7M13 7l3 3-3 3"/>', offset: '<path d="M3 17V9a6 6 0 0 1 6-6h8"/><path class="a" d="M8 17v-6a3 3 0 0 1 3-3h6"/>', fillet: '<path d="M3 17v-6M9 3h8"/><path class="a" d="M3 11c0-5 3-8 8-8"/>', chamfer: '<path d="M3 17v-6M10 3h7"/><path class="a" d="M3 11l7-8"/>', split: '<path class="a" d="M2 10h5M13 10h5"/><path d="M10 4v12"/>', join: '<path class="a" d="M2 14l8-8 8 8"/><circle cx="10" cy="6" r="2"/>', explode: '<path class="a" d="M7 7L2 2M13 7l5-5M7 13l-5 5M13 13l5 5"/><path d="M8 8h4v4H8z"/>',
  move: '<path class="a" d="M10 2v16M2 10h16M7 5l3-3 3 3M7 15l3 3 3-3M5 7l-3 3 3 3M15 7l3 3-3 3"/>', copy: '<path d="M3 3h9v9H3z"/><path class="a" d="M8 8h9v9H8z"/>', rotate: '<path class="a" d="M16 10a6 6 0 1 1-2-4.5M14 2v4h-4"/>', mirror: '<path class="d" d="M10 2v16"/><path d="M8 5v10H2z"/><path class="a" d="M12 5v10h6z"/>', scale: '<path d="M3 11h6v6H3z"/><path class="a" d="M3 8V3h14v14h-5M12 8l5-5M13 3h4v4"/>', erase: 'M3 13l8-9 6 5-7 8H6zM7 9l6 5M4 17h13', undo: '<path class="a" d="M4 8h8a5 5 0 0 1 0 10H8M8 3L3 8l5 5"/>', redo: '<path class="a" d="M16 8H8a5 5 0 0 0 0 10h4M12 3l5 5-5 5"/>',
  dim: '<path d="M3 4v13M17 4v13"/><path class="a" d="M3 8h14M6 5.500L3 8l3 2.500M14 5.500L17 8l-3 2.500"/>', dim_linear: '<path d="M3 17V7M17 12V7"/><path class="a" d="M3 9h14M5 7L3 9l2 2M15 7l2 2-2 2"/>', dim_aligned: '<path d="M2 12l4 4M12 2l4 4"/><path class="a" d="M4 14L14 4M4 10.500V14h3.500M10.500 4H14v3.500"/>', dim_radius: '<circle cx="9" cy="11" r="7"/><path class="a" d="M9 11l5-5M10.500 6H14v3.500"/>', dim_diameter: '<circle cx="10" cy="10" r="7"/><path class="a" d="M5 15L15 5M5 11.500V15h3.500M11.500 5H15v3.500"/>', dim_angle: '<path d="M3 17L14 3M3 17h15"/><path class="a" d="M10 8c3 2 4 5 4 9"/>',
  text: '<path class="a" d="M4 5V3h12v2M10 3v14M7.500 17h5"/>', leader: '<path d="M8 7h10"/><path class="a" d="M3 16l5-9M3 12v4l3.500-2"/>', gdt: '<path d="M1 6h18v8H1zM7 6v8M14 6v8"/><circle class="a" cx="4" cy="10" r="1.700"/>', datum: '<path d="M6 2h8v8H6zM10 10v4"/><path class="f" d="M10 13l4 5H6z"/>', surface: '<path class="a" d="M3 10l4 7 8-14h4"/>',
  constrain_horizontal: 'M2 15h16M7 4v7M13 4v7M7 7.500h6', constrain_vertical: 'M16 2v16M4 5l3.500 8L11 5', constrain_parallel: 'M6 17L10 3M12 17l4-14', constrain_perpendicular: 'M3 16h14M10 16V4', constrain_tangent: '<circle cx="10" cy="12" r="5"/><path class="a" d="M2 7h16"/>', constrain_equal: 'M4 8h12M4 13h12', constrain_concentric: '<circle cx="10" cy="10" r="7"/><circle class="a" cx="10" cy="10" r="3"/>', constrain_coincident: '<path d="M2 16l8-6 8 6"/><circle class="a" cx="10" cy="10" r="2.500"/>', constrain_on: '<path d="M2 15L18 5"/><circle class="a" cx="10" cy="10" r="2.500"/>', constrain_fixed: 'M10 3v13M5 6h10M4 12c0 4 3 5 6 5s6-1 6-5', constrain: '<path d="M3 9a4 4 0 0 1 8 0M9 11a4 4 0 0 0 8 0"/><path class="a" d="M14 2v5M11.500 4.500h5"/>', unconstrain: '<path d="M3 9a4 4 0 0 1 8 0M9 11a4 4 0 0 0 8 0"/><path class="a" d="M12 3l4 4M16 3l-4 4"/>',
  opendxf: '<path d="M2 16V4h5l2 2h8v3"/><path class="a" d="M10 9v8M6.500 13.500L10 17l3.500-3.500"/>', sheet: '<path d="M2 4h16v12H2zM11 12h7M11 12v4"/><circle class="a" cx="6.500" cy="9" r="2.600"/>',
  to_sheet: '<path d="M2 4h16v12H2zM11 12h7M11 12v4"/><path class="a" d="M6.500 1v9M3.500 7l3 3 3-3"/>',
  hatch: '<path d="M3 3h14v14H3z"/><path class="a" d="M3 9l6-6M3 15L15 3M5 17L17 5M11 17l6-6"/>', array_rect: '<path d="M2.500 11.500h6v6h-6z"/><path class="a" d="M2.500 2.500h6v6h-6zM11.500 2.500h6v6h-6zM11.500 11.500h6v6h-6z"/>', array_polar: '<circle class="d" cx="10" cy="10" r="6.500"/><circle cx="10" cy="3.500" r="2"/><circle class="a" cx="16.500" cy="10" r="2"/><circle class="a" cx="10" cy="16.500" r="2"/><circle class="a" cx="3.500" cy="10" r="2"/>',
  pdf: '<path d="M4 9V2h8l4 4v3M12 2v4h4M4 17v1h12v-1"/><text x="10" y="15.500">PDF</text>', dxf: '<path d="M4 9V2h8l4 4v3M12 2v4h4M4 17v1h12v-1"/><text x="10" y="15.500">DXF</text>', png: '<path d="M2 3h16v14H2z"/><path class="a" d="M2 15l5-6 4 4 2-2 5 5"/><circle cx="13.500" cy="7" r="1.500"/>', print: '<path d="M5 8V2h10v6M5 14H2V8h16v6h-3"/><path class="a" d="M5 11.500h10V18H5z"/>',
  catpart: '<path d="M2 6l8-4 8 4-8 4z"/><path class="a" d="M2 11v3l8 4 8-4v-3"/>', catdrawing: '<path d="M2 3h16v14H2zM10 13h8M10 13v4"/><path class="a" d="M4.500 10.500V6h6v4.500z"/>',
  file: 'M5 2h7l4 4v12H5zM12 2v4h4M8 12h5M8 15h5', eye: 'M1 10c4-6 14-6 18 0-4 6-14 6-18 0zM10 8a2 2 0 1 0 .1 0', lock: 'M5 9h10v8H5zM7 9V6a3 3 0 0 1 6 0v3', unlock: 'M5 9h10v8H5zM7 9V6a3 3 0 0 1 6 0'
};
function icon(id) { const s = ICON[id] || ICON.file; return `<svg viewBox="0 0 20 20">${s[0] === '<' ? s : `<path d="${s}"/>`}</svg>`; }

function buildRibbon() {
  const bar = $('ribbon'); bar.textContent = '';
  for (const g of list(setupData.ribbon)) {
    const box = el('div', 'group'), tools = el('div', 'tools'), small = el('div', 'small');
    box.dataset.group = g.id;
    for (const k of list(g.tools)) {
      const b = el('button', k.big ? 'big' : ''), w = list(k.words);
      b.innerHTML = icon(k.id);
      b.append(el('span', 'label', k.title));
      b.dataset.tool = k.id;
      b.title = k.title + (w.length ? '  (' + w.join(', ') + ')' : '') + '\n' + k.tip;
      b.setAttribute('aria-label', k.title);
      b.onclick = () => { closeFloats(); send({ op: 'tool', name: k.id }); over.focus(); };
      (k.big ? tools : small).append(b);
    }
    tools.append(small); box.append(tools, el('div', 'name', g.title)); bar.append(box);
  }
  const box = el('div', 'group'), tools = el('div', 'tools toggles');
  const toggle = (name, key, act) => { const b = el('button'); b.innerHTML = '<i></i>'; b.append(el('span', '', t(name))); if (key) b.append(el('kbd', '', key)); b.dataset.sw = name; b.title = t(name + '_tip'); b.onclick = () => { act(b); over.focus(); }; tools.append(b); };
  toggle('snap', 'F3', () => send({ op: 'switch', name: 'Snap', on: !st.Snap }));
  toggle('ortho', 'F8', () => send({ op: 'switch', name: 'Ortho', on: !st.Ortho }));
  toggle('grid', 'F7', toggleGrid);
  toggle('auto', '', () => send({ op: 'switch', name: 'Auto', on: !st.Auto }));
  toggle('paper', '', () => togglePaper());
  const b = el('button', '', t('kinds')); b.title = t('kinds_tip'); b.onclick = kindsMenu; tools.append(b);
  box.append(tools, el('div', 'name', t('snap_group'))); bar.append(box);
  layoutRibbon(); markRibbon();
}
function layoutRibbon() {                 // names under the main tools while there is room, else a third row
  const bar = $('ribbon');
  bar.classList.remove('dense', 'tight', 'tiny');
  const out = bar.querySelector('[data-group=output]');
  out.classList.remove('named');
  const bigs = [...bar.querySelectorAll('.tools > button.big')];
  if (bar.scrollWidth <= bar.clientWidth) return;
  bigs.reverse().forEach(b => { b.classList.remove('big'); b.parentNode.querySelector('.small').prepend(b); });
  for (const k of ['dense', 'tight', 'tiny']) if (bar.scrollWidth > bar.clientWidth) bar.classList.add(k);
  out.classList.toggle('named', !bar.classList.contains('tight'));      // the ways out carry their names where there is room
  if (bar.scrollWidth > bar.clientWidth) out.classList.remove('named');
}
function markRibbon() {
  document.querySelectorAll('#ribbon button[data-tool]').forEach(b => { b.classList.toggle('on', b.dataset.tool === st.tool); if (b.dataset.tool === 'undo') b.disabled = !st.undo && !st.view.pts.length; if (b.dataset.tool === 'redo') b.disabled = !st.redo; });
  const sw = { snap: st.Snap, ortho: st.Ortho, auto: st.Auto, grid: showGrid, paper: showPaper };
  document.querySelectorAll('#ribbon button[data-sw]').forEach(b => b.classList.toggle('on', !!sw[b.dataset.sw]));
}
function togglePaper(on) { showPaper = on === undefined ? !showPaper : on; markRibbon(); fit(); }
function toggleGrid() { showGrid = !showGrid; markRibbon(); drawBase(); find(); later(); }
function kindsMenu() {
  const m = $('menu');
  if (m.classList.contains('on') && m.dataset.of === 'kinds') { m.classList.remove('on'); return; }
  closeFloats(); m.textContent = ''; m.dataset.of = 'kinds';
  for (const k of ORDER) {
    const y = el('label'), i = el('input'); i.type = 'checkbox'; i.checked = st.allModes.includes(k);
    i.onchange = () => send({ op: 'modes', modes: ORDER.filter((_, j) => m.querySelectorAll('input')[j].checked) });
    y.append(i, el('span', '', t('snap_' + k))); m.append(y);
  }
  m.style.left = ''; m.style.right = '8px'; m.style.top = '6px'; m.classList.add('on');
}

// ---------------------------------------------------------------- strip, panels, buttons on the sheet
function control(f, change) {             // the input of a field of MATLAB: {key, label, kind, value, choices}
  let i;
  if (f.kind === 'choice') { i = el('select'); if (f.value === '') i.append(new Option('–', '')); list(f.choices).forEach(c => i.append(new Option(c[1], c[0], c[0] === f.value, c[0] === f.value))); }
  else { i = el('input'); i.type = f.kind === 'flag' ? 'checkbox' : 'text'; if (f.kind === 'flag') i.checked = i.defaultChecked = !!f.value; else i.value = i.defaultValue = f.value; }
  i.dataset.key = f.key;
  i.onchange = () => change(f.key, f.kind === 'flag' ? i.checked : i.value);
  i.onkeydown = e => { if (e.key === 'Enter' && f.kind !== 'flag') { i.blur(); over.focus(); e.stopPropagation(); } };
  return i;
}
function keepFocus(box, build) {          // the panel built again, the field in use still in use
  const a = document.activeElement, key = box.contains(a) && a.dataset ? a.dataset.key : null;
  box.textContent = ''; build();
  if (key) { const i = [...box.querySelectorAll('[data-key]')].find(k => k.dataset.key === key); if (i) i.focus(); }
}
function buildOptions() {
  const box = $('options');
  keepFocus(box, () => st.options.forEach(f => { const y = el('label'), i = control(f, (name, value) => send({ op: 'option', name, value })); f.kind === 'flag' ? y.append(i, el('span', '', f.label)) : y.append(el('span', '', f.label), i); box.append(y); }));
}
function buildFields() {
  const box = $('fields');
  keepFocus(box, () => {
    box.append(el('h3', '', t('properties')));
    if (!st.fields.length) { box.append(el('p', '', t('properties_none'))); return; }
    for (const f of st.fields) { const r = el('div', 'row'); r.append(el('label', '', f.label), f.kind === 'shown' ? el('span', '', f.value) : control(f, (key, value) => send({ op: 'property', key, value }))); box.append(r); }
    if (st.sel.length === 1 && st.ties.length) {
      box.append(el('h3', '', t('ties')));
      for (const k of st.ties) { const r = el('div', 'tie'), b = el('button', '', '✕'); b.title = t('untie_tip'); b.onclick = () => send({ op: 'untie', id: k.id }); r.append(el('span', '', k.title), b); box.append(r); }
    }
  });
}
function buildLayers() {
  const box = $('layers');
  if (box.contains(document.activeElement) && document.activeElement.type === 'text' && document.activeElement.value) return;
  box.textContent = ''; box.append(el('h3', '', t('layers')));
  const set = (y, field, value) => send({ op: 'layer', do: 'set', name: y.name, field, value });
  for (const y of st.layers) {
    const r = el('div', 'layer' + (y.current ? ' on' : ''));
    const tool = (html, cls, title, act) => { const b = el('button', cls); b.innerHTML = html; b.title = title; b.setAttribute('aria-label', title + ': ' + y.title); b.onclick = act; return b; };
    const colour = tool('', 'ink', t('layer_color'), e => inkMenu(e, y, set)); colour.style.background = ink(y.color);
    const who = el('button', 'who', y.title); who.title = t('layer_use') + ' (' + y.count + ')'; who.onclick = () => send({ op: 'layer', do: 'use', name: y.name });
    const kind = el('select'); kind.title = t('layer_type');
    for (const k of ['continuous', 'center', 'hidden', 'phantom']) kind.append(new Option(t('type_' + k), k, k === y.linetype, k === y.linetype));
    kind.onchange = () => set(y, 'linetype', kind.value);
    const gone = y.fixed ? el('span') : tool('✕', '', t('layer_remove'), () => send({ op: 'layer', do: 'remove', name: y.name }));
    r.append(tool(icon('eye'), y.visible ? '' : 'off', t(y.visible ? 'layer_hide' : 'layer_show'), () => set(y, 'visible', !y.visible)),
      tool(icon(y.locked ? 'lock' : 'unlock'), y.locked ? '' : 'off', t(y.locked ? 'layer_unlock' : 'layer_lock'), () => set(y, 'locked', !y.locked)), colour, who, kind, gone);
    box.append(r);
  }
  const a = el('div', 'add'), i = el('input'), b = el('button', 'plain', t('layer_add'));
  i.type = 'text'; i.placeholder = t('layer_new'); b.onclick = () => { const name = i.value; i.value = ''; b.focus(); if (name.trim()) send({ op: 'layer', do: 'add', name }); };
  i.onkeydown = e => { if (e.key === 'Enter') { b.click(); e.stopPropagation(); } };
  a.append(i, b); box.append(a);
}
function inkMenu(e, y, set) {
  const m = $('menu'); closeFloats(); m.textContent = ''; m.dataset.of = y.name;
  const box = el('div', 'inks');
  for (const c of [7, 1, 2, 3, 4, 5, 6, 8, 9, 30]) { const b = el('button'); b.style.background = ink(c); b.title = String(c); b.onclick = () => { m.classList.remove('on'); set(y, 'color', String(c)); }; box.append(b); }
  const w = el('label'), i = el('input'); i.type = 'text'; i.value = y.color; i.style.width = '52px';
  i.onchange = () => { m.classList.remove('on'); set(y, 'color', i.value); };
  w.append(el('span', '', t('layer_number')), i);
  const u = el('label'), k = el('input'); k.type = 'text'; k.value = short(y.width, 3); k.style.width = '52px';
  k.onchange = () => { m.classList.remove('on'); set(y, 'width', k.value); };
  u.append(el('span', '', t('layer_width')), k); m.append(box, w, u);
  m.style.right = '8px'; m.style.top = '6px'; m.classList.add('on');
}
function buildPaper() {                   // the paper and its title block, folded until it is needed
  const box = $('paper'), f = {};
  if (box.contains(document.activeElement) && document.activeElement.type === 'text' && document.activeElement.value !== document.activeElement.defaultValue) return;
  st.paperFields.forEach(k => { f[k.key] = k; });
  keepFocus(box, () => {
    const h = el('button', 'fold', (paperOpen ? '▾ ' : '▸ ') + t('paper_head')), z = paperOf();
    h.title = t('paper_fold'); h.setAttribute('aria-expanded', paperOpen); h.append(el('span', '', `${st.paper.size} · ${st.paper.text}`));
    h.onclick = () => { paperOpen = !paperOpen; buildPaper(); if (paperOpen) togglePaper(true); };
    box.append(h);
    if (!paperOpen) return;
    for (const k of st.paperFields) {
      const r = el('div', 'row'), i = control(k, (key, value) => send({ op: 'paper', key, value }));
      if (k.key === 'date') i.placeholder = t('paper_today');
      r.append(el('label', '', k.label), i); box.append(r);
      if (k.key === 'scale') {
        const d = el('div', 'do'), a = el('button', 'plain', t('paper_fitscale')); a.title = t('paper_fitscale_tip'); a.onclick = () => send({ op: 'paper', key: 'fitscale', value: '' }); d.append(a);
        if (st.paper.at) { const b = el('button', 'plain', t('paper_centre')); b.title = t('paper_centre_tip'); b.onclick = () => send({ op: 'paper', key: 'centre', value: '' }); d.append(b); }
        box.append(d, el('p', z.fits ? '' : 'bad', t(z.fits ? 'paper_ok' : 'paper_over')));
      }
    }
    box.append(el('p', '', t('paper_note')));
  });
}
function offer(q) {                       // a question with a button for each answer: a part of the design, a printer
  const box = $('help'); closeFloats(); box.textContent = '';
  box.append(el('h3', '', t(q.title)));
  const b = el('div', 'parts');
  list(q.items).forEach(p => { const i = el('button', 'plain', p.name); i.onclick = () => { closeFloats(); over.focus(); send({ op: q.op, id: p.id }); }; b.append(i); });
  box.append(b); box.classList.add('on');
}
function buildNav() {
  const n = $('nav'); n.textContent = '';
  const add = (s, key, act) => { const b = el('button', '', s); b.title = t(key + '_tip'); b.onclick = () => { act(b); over.focus(); }; n.append(b); return b; };
  add('−', 'zoom_out', () => zoom(1 / 1.3, W / 2, G / 2));
  add('+', 'zoom_in', () => zoom(1.3, W / 2, G / 2));
  add(t('pan'), 'pan', b => { hand = !hand; b.classList.toggle('on', hand); over.className = hand ? 'pan' : (['select', 'pick'].includes(st.wants) ? 'pick' : ''); }).classList.toggle('on', hand);
  add(t('fit'), 'fit', fit);
  add('◐', 'sheet', () => { dark = !dark; drawBase(); drawOver(); buildLayers(); });
  add('?', 'help', help);
  const s = add('☰', 'side', () => { $('side').classList.toggle('off'); s.classList.toggle('on', !$('side').classList.contains('off')); resize(); });
  s.classList.toggle('on', !$('side').classList.contains('off'));
}
function buildBy() {
  const box = $('by'); box.textContent = '';
  const i = ['ΔX', 'ΔY'].map(s => { const k = el('input'); k.type = 'text'; k.value = '0'; box.append(el('span', '', s), k); return k; });
  const b = el('button', 'plain'); b.append(el('span', '', t('shift'))); b.title = t('shift_tip');
  b.onclick = () => send({ op: 'shift', dx: i[0].value, dy: i[1].value });
  i.forEach(k => { k.onkeydown = e => { if (e.key === 'Enter') { b.click(); e.stopPropagation(); } }; });
  box.append(b);
}
function help() {
  const box = $('help');
  if (box.classList.contains('on')) { box.classList.remove('on'); return; }
  closeFloats(); box.textContent = '';
  box.append(el('h3', '', t('help')));
  const o = el('ol'); for (let k = 1; T['help_step' + k]; k++) o.append(el('li', '', T['help_step' + k])); box.append(o);
  const b = el('table'); for (let k = 1; T['help_key' + k]; k++) { const r = el('tr'); r.append(el('td', '', T['help_key' + k]), el('td', '', T['help_what' + k])); b.append(r); } box.append(b);
  box.classList.add('on');
}

// ---------------------------------------------------------------- the size of the page
let lastWidth = 0;
new ResizeObserver(() => setTimeout(() => {      // later: a change of the layout in here is an error
  if (lastWidth !== document.body.clientWidth) {
    if (!lastWidth && document.body.clientWidth < 700) $('side').classList.add('off');
    lastWidth = document.body.clientWidth;
    if (setupData) { buildRibbon(); buildNav(); }
  }
  resize();
}, 0)).observe($('sheet'));
