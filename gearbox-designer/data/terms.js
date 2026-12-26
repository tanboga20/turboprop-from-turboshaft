// The explanations of the words of the glossary in the window of the app. gbd.tools.TermHelp
// loads this script in an HTML component of the window that nobody sees; GBD holds the
// glossary (gbd.terms.windowData). The window's own texts (labels, tables) and the HTML parts
// of the pages are documents of one origin, so the script reaches them all from there. It
//  - wraps every word of the glossary in a span: the first one of a card, a table or a text is
//    underlined with dots, the others show the line when the mouse is over them;
//  - on a click, or Enter on an underlined word, shows its explanation in a box beside it,
//    over the page, so nothing moves; Esc or a click elsewhere closes it;
//  - on F1 lists the words of the glossary that the page holds now.
// A click on the image of a formula lists the symbols of the formula, one on a symbol that
// MATLAB draws beside a field explains it. The texts of buttons,
// fields, trees and tabs keep their own click and have no marks.
// Events to MATLAB: ready, open (a tool), glossary (a word of it), marks (for the tests).
function gbdTerms(host, top, GBD) {
  'use strict';
  var main = top.document, lang = GBD.lang, page = GBD.page, docs = [], cache = {}, cached = 0, local = null, heard = new WeakSet(),
    box = null, back = null, opened = 0, timer = null, over = null,
    still = false;                             // a picture of the window is being taken: nothing may change
  ['tr', 'en'].forEach(function (l) {          // the symbols by name
    var by = {};
    GBD[l].symbols.forEach(function (s) { by[s[0]] = s[1]; });
    GBD[l].symbols = by;
  });
  var INLINE = /^(SPAN|B|I|EM|STRONG|SUB|SUP|CODE|U|SMALL|ABBR|MARK|FONT)$/;
  var SKIP = 'script,style,button,input,select,textarea,svg,canvas,a,[contenteditable],[role=tree],[role=menu],' +
    '[role=listbox],[role=tablist],.vc-latexlabel,.mwTree,.mwTreeNode,.tabBar,.mwPushButton,.mwDropDown,.mwListBox,.counts,.pill,' +
    '.badge,.kind,[data-noterms],#gbd-terms h4,#gbd-terms summary';
  var CSS = '.gbd-t{cursor:help}.gbd-1{text-decoration:underline dotted 1px;text-underline-offset:2px;' +
    'text-decoration-color:#7a8ba3}.gbd-t:hover,.gbd-t.gbd-on{text-decoration:underline solid 1px;' +
    'text-underline-offset:2px;color:#1b5ca8}.gbd-t:focus-visible{outline:2px solid #1b5ca8;outline-offset:1px;' +
    'border-radius:2px}.vc-latexlabel.gbd-t .MathEquation{border-bottom:1px dotted #7a8ba3}img.gbd-f{cursor:help}img.gbd-f:focus-visible{outline:2px solid #1b5ca8}';
  var BOX = '#gbd-terms{position:fixed;z-index:2147483000;box-sizing:border-box;width:380px;max-width:calc(100vw - 16px);' +
    'max-height:min(440px,calc(100vh - 16px));overflow-y:auto;background:#fff;color:#1d2733;border:1px solid #cfd6df;' +
    'border-radius:10px;box-shadow:0 2px 6px rgba(16,24,40,.12),0 10px 28px rgba(16,24,40,.18);padding:12px 16px 13px;' +
    'font:13px/1.5 "Segoe UI",Arial,sans-serif;text-align:left;cursor:default;user-select:text;overflow-wrap:break-word}' +
    '#gbd-terms:focus{outline:none}#gbd-terms *{box-sizing:border-box}' +
    '#gbd-terms h4{margin:0 26px 5px 0;font-size:14.5px;line-height:1.35;font-weight:600}' +
    '#gbd-terms h4 small{font-size:11.5px;font-weight:400;color:#5b6675;margin-left:7px}' +
    '#gbd-terms p{margin:0 0 5px}#gbd-terms .here{background:#f1f5fb;border-radius:6px;padding:4px 9px}' +
    '#gbd-terms .here span{color:#5b6675}#gbd-terms .go:empty{display:none}#gbd-terms .go{margin:9px 0 0;display:flex;flex-wrap:wrap;gap:3px 16px}' +
    '#gbd-terms button{font:600 12.5px "Segoe UI",Arial,sans-serif;color:#1b5ca8;background:none;border:0;padding:2px 0;' +
    'margin:0;cursor:pointer;text-align:left}#gbd-terms button:hover{text-decoration:underline}' +
    '#gbd-terms button:focus-visible,#gbd-terms summary:focus-visible{outline:2px solid #1b5ca8;outline-offset:2px;border-radius:3px}' +
    '#gbd-terms .x{position:absolute;right:8px;top:7px;width:26px;height:26px;font-size:17px;line-height:20px;' +
    'font-weight:400;color:#5b6675;text-align:center}' +
    '#gbd-terms details{border-top:1px solid #eef0f3;padding:5px 0}#gbd-terms summary{cursor:pointer;font-weight:600}' +
    '#gbd-terms summary small{font-weight:400;color:#5b6675;margin-left:6px;font-size:11.5px}' +
    '#gbd-terms details p{padding:3px 0 2px 15px}#gbd-terms details .go{margin:3px 0 4px;padding-left:15px}';

  function L() {                               // the glossary with the symbols of the open page before it
    var base = GBD[lang], own = local && local.lang === lang && local.id === page ? local : null, all, at, by;
    if (!base.by) { base.by = byPattern(base); }
    if (!own) { return base; }
    if (own.all) { return own.all; }
    at = base.entries.length;
    by = {};
    base.forms.forEach(function (f) { by[f[0]] = 1; });
    all = { words: base.words, entries: base.entries.concat(own.entries), symbols: Object.assign({}, base.symbols) };
    own.symbols.forEach(function (s) { all.symbols[s[0]] = [s[1][0] + at]; });
    all.forms = own.forms.map(function (f) { by[f[0]] = 2; return [f[0], [f[1][0] + at], f[2]]; })
      .concat(base.forms.filter(function (f) { return by[f[0]] === 1; }))
      .sort(function (a, b) { return b[2] - a[2]; });
    all.by = byPattern(all);
    own.all = all;
    return all;
  }
  function byPattern(all) {                    // the entries a pattern stands for: a mark keeps its pattern
    var by = {};
    all.forms.forEach(function (f) { by[f[0]] = f[1]; });
    return by;
  }
  function every(list) { return Array.prototype.slice.call(list); }

  // ---- finding the words: gbd.terms.find does the same in MATLAB
  function find(text) {                        // [first, last + 1, pattern of the form]
    var all = L(), found = cache[text], m, re = all.regex, j;
    if (cache.of !== all) { cache = { of: all }; cached = 0; found = undefined; }
    if (found) { return found; }
    if (!re) {
      re = all.regex = new RegExp(GBD.before + '(?:' + all.forms.map(function (f) { return '(' + f[0] + ')'; }).join('|') +
        ')' + GBD.after, 'g');
    }
    found = [];
    re.lastIndex = 0;
    while ((m = re.exec(text))) {
      for (j = 1; m[j] === undefined; j++) { }
      found.push([m.index, m.index + m[0].length, all.forms[j - 1][0]]);
    }
    if (++cached > 8000) { cache = { of: all }; cached = 0; }
    cache[text] = found;
    return found;
  }
  function meaning(all) {                      // of the entries of one word, the one the open page means
    var own = null, common = null;
    all.forEach(function (k) {
      var where = L().entries[k].where;
      if (!where.length) { common = common === null ? k : common; } else if (where.indexOf(page) >= 0) { own = k; }
    });
    return own === null ? common : own;
  }
  function entry(pattern) { return meaning(L().by[pattern] || []); }
  function entryOf(el) {                       // of a mark: by its pattern, or by the name of a drawn symbol
    return el.hasAttribute('data-symbol') ? symbols(el.getAttribute('data-symbol'))[0] : entry(el.getAttribute('data-form'));
  }

  // ---- marking them
  function shownNow(el) {
    return el.getClientRects().length > 0 && el.ownerDocument.defaultView.getComputedStyle(el).visibility !== 'hidden';
  }
  function blockOf(el) { return el.closest('.card,table,section,.mwLabel,.mwTable,body') || el; }
  function unwrap(el) {
    every(el.querySelectorAll('span.gbd-t[data-form]')).forEach(function (s) {
      var p = s.parentNode;
      while (s.firstChild) { p.insertBefore(s.firstChild, s); }
      p.removeChild(s);
      p.normalize();
    });
  }
  function runs(doc) {                         // the texts: the element, its text nodes with their places, the letters
    var F = doc.defaultView.NodeFilter, all = new Map(), now = null, sub = null, n, p, inSub;
    var walk = doc.createTreeWalker(doc.body, F.SHOW_TEXT | F.SHOW_ELEMENT, { acceptNode: function (x) {
      if (x.nodeType !== 1) { return F.FILTER_ACCEPT; }
      return x.matches(SKIP) ? F.FILTER_REJECT : x.tagName === 'BR' ? F.FILTER_ACCEPT : F.FILTER_SKIP;
    } });
    while ((n = walk.nextNode())) {
      if (n.nodeType === 1) { if (now) { now.text += '\n'; } continue; }
      p = n.parentElement;
      inSub = null;
      while (p && INLINE.test(p.tagName) && !p.classList.contains('mwTextLine')) {
        if (p.tagName === 'SUB' || p.tagName === 'SUP') { inSub = p; }
        p = p.parentElement;
      }
      if (!p) { continue; }
      if (!now || now.el !== p) {
        now = all.get(p);
        if (now) { now.text += '\n'; } else { now = { el: p, nodes: [], text: '' }; all.set(p, now); }
        sub = null;
      }
      if (inSub && inSub !== sub) { now.text += inSub.tagName === 'SUB' ? '_' : '^'; }
      sub = inSub;
      now.nodes.push([n, now.text.length, inSub]);
      now.text += n.data;
    }
    return every(all.values ? Array.from(all.values()) : []);
  }
  function wrap(doc, run, a, b, form, first) {
    var r = doc.createRange(), i, start = null, end = null, s, n;
    for (i = 0; i < run.nodes.length; i++) {
      n = run.nodes[i];
      if (start === null && a < n[1] + n[0].data.length) { start = [n[0], Math.max(0, a - n[1]), n[2]]; }
      if (b <= n[1] + n[0].data.length) { end = [n[0], b - n[1], n[2]]; break; }
    }
    if (!start || !end || end[1] < 0) { return; }
    try {
      r.setStart(start[0], start[1]);
      if (end[2] && end[2] !== start[2]) { r.setEndAfter(end[2]); } else { r.setEnd(end[0], end[1]); }
      s = doc.createElement('span');
      s.className = first ? 'gbd-t gbd-1' : 'gbd-t';
      s.setAttribute('data-form', form);
      if (first) { s.tabIndex = 0; s.setAttribute('role', 'button'); s.setAttribute('aria-haspopup', 'dialog'); }
      s.appendChild(r.extractContents());
      r.insertNode(s);
    } catch (e) { GBD.error = String(e); }
  }
  function scan(d) {                           // the texts that are new or changed since the last look
    var doc = d.doc, known = d.known, fresh = [], seen = new Map();
    if (!doc.body) { return; }
    runs(doc).forEach(function (run) {
      var before = known.get(run.el), hits = find(run.text), state = [lang, page, L().forms.length, run.text].join('\n');
      // MATLAB may write a label again after its words were marked: looked at is not yet marked
      if ((before === state && (!hits.length || run.el.querySelector('span.gbd-t[data-form]'))) ||
        (hits.length && !shownNow(run.el))) { return; }                             // a hidden part: when it is shown
      known.set(run.el, state);
      if (before !== undefined || hits.length) { fresh.push(run.el); }
    });
    if (fresh.length) {
      fresh.forEach(unwrap);
      runs(doc).forEach(function (run) {
        var block, have, hits, own, i;
        if (fresh.indexOf(run.el) < 0) { return; }
        block = blockOf(run.el);
        have = seen.get(block);
        if (!have) {
          have = {};
          block.querySelectorAll('.gbd-1').forEach(function (s) { have[entryOf(s)] = 1; });
          seen.set(block, have);
        }
        own = run.el.closest('[data-own]');      // an explanation does not lead to itself
        hits = find(run.text).map(function (h) { return [h[0], h[1], h[2], entry(h[2])]; }).filter(function (h) {
          return h[3] !== null && !(own && own.dataset.own === L().entries[h[3]].id);
        });
        hits.forEach(function (h) { h[4] = !have[h[3]]; have[h[3]] = 1; });
        for (i = hits.length - 1; i >= 0; i--) { wrap(doc, run, hits[i][0], hits[i][1], hits[i][2], hits[i][4]); }
      });
    }
    every(doc.querySelectorAll('.vc-latexlabel')).forEach(function (label) {      // a symbol MATLAB draws
      var name = drawn(label), on = name !== '' && symbols(name).length === 1 && shownNow(label);
      if (label.getAttribute('data-symbol') === (on ? name : null)) { return; }
      label.classList.toggle('gbd-t', on);
      if (on) { label.setAttribute('data-symbol', name); } else { label.removeAttribute('data-symbol'); }
    });
    every(doc.querySelectorAll('img[data-tex]:not(.gbd-f)')).forEach(function (img) {
      if (symbols(img.getAttribute('data-tex')).length) {
        img.classList.add('gbd-f');
        img.tabIndex = 0;
        img.setAttribute('role', 'button');
      }
    });
  }
  function drawn(label) {                      // the source form of a symbol MATLAB draws: z_1, K_Hβ; '' for others
    var parts = every(label.querySelectorAll('.MathText')).map(function (t) { return [t.textContent, t.closest('.VBox')]; }),
      base = '', sub = '';
    parts.forEach(function (p) { if (!p[1]) { base += p[0]; } else { sub += p[0]; } });
    base = base.trim();
    sub = sub.replace(/[\s*]/g, '');
    return /^[A-Za-zα-ωΑ-Ω]{1,3}$/.test(base) ? base + (sub ? '_' + sub : '') : '';
  }
  function symbols(tex) {                      // the entries of the symbols of a formula, from its TeX
    var found = [], s = tex, re = /([A-Za-zα-ωΑ-Ω]{1,3})\s*(?:_(?:\{([^{}]*)\}|([A-Za-z0-9α-ω])))?/g, m, name, k;
    Object.keys(GBD.greek).forEach(function (g) { s = s.split('\\' + g).join(' ' + GBD.greek[g]); });
    s = s.replace(/\\(text|mathrm|operatorname)\{[^{}]*\}/g, ' ').replace(/\\[a-zA-Z]+/g, ' ');
    if (/^[A-Za-zα-ωΑ-Ω]{1,3}(_[A-Za-z0-9α-ωΑ-Ω,]+)?$/.test(tex)) {              // a symbol alone, not TeX
      s = tex.replace(/_(.*)$/, '_{$1}');
    }
    while ((m = re.exec(s))) {
      name = m[1] + (m[2] || m[3] ? '_' + (m[2] || m[3]).replace(/\s+/g, '') : '');
      while (name && !Object.prototype.hasOwnProperty.call(L().symbols, name)) {      // F_t1 and S_H,min by F_t, S_H
        name = /,[^,]*$/.test(name) ? name.replace(/,[^,]*$/, '') : /_.*[1-9]$/.test(name) ? name.slice(0, -1).replace(/_$/, '') : '';
      }
      k = name ? meaning(L().symbols[name]) : null;
      if (k !== null && found.indexOf(k) < 0) { found.push(k); }
    }
    return found;
  }

  // ---- the box
  function typeset(s) {                        // the symbols of a text of the glossary: K_γ, C_{0,req}, 10^6
    return s.replace(/(^|[^A-Za-zα-ωΑ-Ω\\_])([A-Za-zα-ωΑ-Ω]{1,3})_(\{[^{}]*\}|[A-Za-z0-9α-ωΑ-Ω]+(?:,[A-Za-z0-9α-ωΑ-Ω]+)*)/g,
      function (m, before, base, sub) { return before + base + '<sub>' + sub.replace(/[{}]/g, '') + '</sub>'; })
      .replace(/\^(\{[^{}]*\}|[−-]?[A-Za-z0-9]+)/g, function (m, up) { return '<sup>' + up.replace(/[{}]/g, '') + '</sup>'; });
  }
  function text(k, inList) {                   // the text of an entry of the page itself has its paragraphs
    var e = L().entries[k], title = typeset(e.title),
      s = typeset(e.known === undefined ? '<p>' + e.text + '</p>' : e.text) + '<div class="go">';
    if (e.page && e.page !== page) { s += '<button data-open="' + e.page + '">' + e.pageText + '</button>'; }
    if (e.known !== false) { s += '<button data-word="' + k + '">' + L().words.more + '</button>'; }
    s += '</div>';
    return inList ? '<details data-own="' + e.own + '"><summary>' + title + '<small>' + e.kind + '</small></summary>' + s + '</details>' :
      '<div data-own="' + e.own + '"><h4>' + title + '<small>' + e.kind + '</small></h4>' + s + '</div>';
  }
  function openBox(html, at, label, k, keyboard) {
    if (box) { box.remove(); } else { back = main.activeElement; }
    box = main.createElement('div');
    box.id = 'gbd-terms';
    box.tabIndex = -1;
    box.setAttribute('role', 'dialog');
    box.setAttribute('aria-label', label);
    box.dataset.k = k;
    box.innerHTML = '<button class="x" aria-label="' + L().words.close + '" title="' + L().words.close + '">\u00d7</button>' + html;
    box.addEventListener('click', boxClick);
    box.addEventListener('keydown', boxKey);
    main.body.appendChild(box);
    place(at);
    opened = Date.now();
    if (keyboard) { (box.querySelector('summary') || box).focus(); }
    later();
  }
  function place(at) {                         // under the word, else above it, inside the window
    var w = box.offsetWidth, h = box.offsetHeight, W = top.innerWidth, H = top.innerHeight,
      x = Math.min(Math.max(8, at.left - 14), Math.max(8, W - w - 8)), y = at.bottom + 7;
    if (y + h > H - 8) { y = at.top - h - 7; }
    if (y < 8) { y = Math.max(8, Math.min(at.bottom + 7, H - h - 8)); }
    box.style.left = x + 'px';
    box.style.top = y + 'px';
  }
  function close() {
    var s = over, b = back;
    if (!box) { return; }
    box.remove();
    box = over = back = null;
    if (s) { s.classList.remove('gbd-on'); }
    try { if (b) { b.focus(); if (s && s.isConnected && s.tabIndex >= 0) { s.focus({ preventScroll: true }); } } } catch (e) { }
  }
  function rectOf(el, x, y) {                  // of the line of el at the point, in the window
    var r = el.getBoundingClientRect(), view = el.ownerDocument.defaultView, dx = 0, dy = 0, f;
    every(el.getClientRects()).forEach(function (q, i) {
      if (i === 0 || (y >= q.top - 1 && y <= q.bottom + 1 && x >= q.left - 1 && x <= q.right + 1)) { r = q; }
    });
    while (view !== top && view.frameElement) {
      f = view.frameElement.getBoundingClientRect();
      dx += f.left;
      dy += f.top;
      view = view.parent;
    }
    return { left: r.left + dx, right: r.right + dx, top: r.top + dy, bottom: r.bottom + dy };
  }
  function show(el, x, y, keyboard) {
    var at = rectOf(el, x, y), k;
    if (el.tagName === 'IMG') {
      openBox('<h4>' + L().words.formula + '</h4>' + symbols(el.getAttribute('data-tex')).map(function (j) {
        return text(j, true); }).join(''), at, L().words.formula, '', keyboard);
    } else {
      k = entryOf(el);
      if (k === null || k === undefined) { return; }
      openBox(text(k, false), at, L().entries[k].id, k, keyboard);
    }
    if (over) { over.classList.remove('gbd-on'); }
    over = el;
    el.classList.add('gbd-on');
  }
  function onPage() {                          // the entries of the words the page holds, by name
    var all = {};
    scanAll();
    docs.forEach(function (d) {
      if (!d.doc.body || (d.frame && !shownNow(d.frame))) { return; }
      d.doc.querySelectorAll('.gbd-t').forEach(function (s) {
        var k = (box && box.contains(s)) || !shownNow(s) ? null : entryOf(s);
        if (k !== null && k !== undefined) { all[k] = 1; }
      });
      d.doc.querySelectorAll('img.gbd-f').forEach(function (img) {
        if (shownNow(img)) { symbols(img.getAttribute('data-tex')).forEach(function (k) { all[k] = 1; }); }
      });
    });
    return Object.keys(all).map(Number).sort(function (a, b) { return L().entries[a].id.localeCompare(L().entries[b].id, lang); });
  }
  function list(keyboard) {
    var all, W = top.innerWidth, w = L().words;
    if (box && box.dataset.k === 'list') { close(); return; }
    all = onPage();
    openBox('<h4>' + w.list + '</h4><p>' + (all.length ? w.listNote : w.none) + '</p><div class="go"><button data-word="">' +
      w.all + '</button></div>' + all.map(function (k) { return text(k, true); }).join(''),
    { left: W - 380, right: W, top: 118, bottom: 118 }, w.list, 'list', keyboard);
  }
  function boxClick(e) {
    var b = e.target.closest('button');
    if (!b) { return; }
    if (b.dataset.open) { host.sendEventToMATLAB('open', b.dataset.open); }
    if (b.dataset.word !== undefined) { host.sendEventToMATLAB('glossary', b.dataset.word === '' ? '' : L().entries[+b.dataset.word].id); }
    if (b.className !== 'x') { back = null; }
    close();
  }
  function boxKey(e) {                         // the arrows from row to row; Tab stays in the box
    var rows = every(box.querySelectorAll('summary')), at = rows.indexOf(e.target), all, i;
    if ((e.key === 'ArrowDown' || e.key === 'ArrowUp') && rows.length) {
      rows[Math.max(0, Math.min(rows.length - 1, at + (e.key === 'ArrowDown' ? 1 : -1)))].focus();
      e.preventDefault();
    } else if (e.key === 'Tab') {
      all = every(box.querySelectorAll('summary,button')).filter(function (x) { return x.offsetParent; });
      i = all.indexOf(main.activeElement);
      all[(i + (e.shiftKey ? -1 : 1) + all.length) % all.length].focus();
      e.preventDefault();
    }
    e.stopPropagation();
  }

  // ---- the documents: the window and the HTML parts in it
  function attach(doc, frame) {
    var st = doc.createElement('style');
    st.textContent = CSS + (doc === main ? BOX : '');
    (doc.head || doc.documentElement).appendChild(st);
    doc.addEventListener('click', function (e) {
      var t = e.target.closest ? e.target.closest('.gbd-t,img.gbd-f') : null;
      if (t && String(doc.defaultView.getSelection()) === '') {
        e.preventDefault();
        e.stopImmediatePropagation();
        show(t, e.clientX, e.clientY, false);
      } else if (box && !box.contains(e.target)) { close(); }
    }, true);
    doc.addEventListener('keydown', function (e) {
      var t = doc.activeElement, on = t && t.classList && (t.classList.contains('gbd-t') || t.classList.contains('gbd-f'));
      if (e.key === 'F1') { list(true); } else if (e.key === 'Escape' && box) { close(); } else if (on &&
        (e.key === 'Enter' || e.key === ' ')) { show(t, -1, -1, true); } else { return; }
      e.preventDefault();
      e.stopImmediatePropagation();
    }, true);
    doc.addEventListener('wheel', function (e) {
      if (box && !box.contains(e.target) && Date.now() - opened > 200) { close(); }
    }, { capture: true, passive: true });
    new doc.defaultView.MutationObserver(later).observe(doc.body, { subtree: true, childList: true, characterData: true,
      attributes: true, attributeFilter: ['style', 'hidden', 'open'] });
    docs.push({ doc: doc, body: doc.body, frame: frame, known: new WeakMap() });
  }
  function bodyOf(f) {                         // the body of an HTML part that is loaded; null for one of another origin
    try { return f.contentDocument.readyState === 'loading' ? null : f.contentDocument.body; } catch (e) { return null; }
  }
  function follow() {                          // the HTML parts: those loaded since, those gone
    docs = docs.filter(function (d) { return !d.frame || (d.frame.isConnected && bodyOf(d.frame) === d.body); });
    every(main.querySelectorAll('iframe')).forEach(function (f) {
      var body = bodyOf(f);
      if (!heard.has(f)) { heard.add(f); f.addEventListener('load', later); }
      if (body && body.firstChild && body.dataset.noterms === undefined && !docs.some(function (d) { return d.frame === f; })) {
        attach(f.contentDocument, f);
      }
    });
  }
  function scanAll() {
    follow();
    docs.forEach(function (d) {
      try { if (!d.frame || shownNow(d.frame)) { scan(d); } } catch (e) { GBD.error = String(e.stack || e); }
    });
  }
  function later() {
    if (!timer && !still) { timer = setTimeout(function () { timer = null; if (!still) { scanAll(); } }, 120); }
  }

  // ---- the messages of MATLAB
  host.addEventListener('lang', function (e) { close(); lang = e.Data; scanAll(); });
  host.addEventListener('page', function (e) {  // {id, lang, entries, forms, symbols}: the open page and its symbols
    var other = e.Data.id !== page;
    if (other) { back = null; close(); }
    page = e.Data.id;
    local = e.Data;
    later();
    if (other) { setTimeout(later, 500); }
  });
  host.addEventListener('list', function () { list(false); });
  host.addEventListener('close', function () { close(); });
  host.addEventListener('still', function (e) { still = Boolean(e.Data); later(); });
  host.addEventListener('ask', function (e) {  // for the tests: what is marked, what the box says
    var q = e.Data || {}, t0 = performance.now(), out, hit = [], r;
    scanAll();
    out = { n: q.n, ms: performance.now() - t0, marks: [], box: '', error: GBD.error || '', docs: docs.length };
    docs.forEach(function (d) {
      if (d.frame && !shownNow(d.frame)) { return; }
      d.doc.querySelectorAll('.gbd-t').forEach(function (s) {
        if (!shownNow(s) || entryOf(s) === null || entryOf(s) === undefined) { return; }
        out.marks.push([s.textContent, L().entries[entryOf(s)].id, s.classList.contains('gbd-1') ? 1 : 0]);
        if ((s.textContent === q.click || L().entries[entryOf(s)].id === q.click) && (!q.within || s.closest(q.within))) { hit.push(s); }
      });
      if (q.formula) { d.doc.querySelectorAll('img.gbd-f').forEach(function (s) { if (shownNow(s)) { hit.push(s); } }); }
    });
    hit = hit[(q.which || 1) - 1];
    if (hit) {
      hit.scrollIntoView({ block: 'center' });
      r = hit.getClientRects()[0] || hit.getBoundingClientRect();
      hit.dispatchEvent(new (hit.ownerDocument.defaultView.MouseEvent)('click', { bubbles: true, cancelable: true,
        clientX: r.left + r.width / 2, clientY: r.top + r.height / 2 }));
    }
    if (q.list) { close(); list(true); }
    if (box) {
      r = box.getBoundingClientRect();
      out.box = box.innerText;
      out.place = [r.left, r.top, r.width, r.height, top.innerWidth, top.innerHeight];
    }
    host.sendEventToMATLAB('marks', JSON.stringify(out));
  });
  attach(main, null);
  setInterval(function () {                    // an HTML part that got another page without telling
    if (every(main.querySelectorAll('iframe')).some(function (f) {
      var body = shownNow(f) ? bodyOf(f) : null;
      return body && body.firstChild && body.dataset.noterms === undefined &&
        !docs.some(function (d) { return d.frame === f && d.body === body; });
    })) { later(); }
  }, 1000);
  later();
  host.sendEventToMATLAB('ready', '1');
}
