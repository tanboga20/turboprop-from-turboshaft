// The options of a choice as pictures under its field (gbd.tools.PictureChoice). MATLAB sends
// value (the chosen option, '' for none), open, on (false: locked) and the options the other
// inputs rule out with the reason (unfit, why) as the Data of the component; the page answers with the events "click": "=value" an option was chosen, "+" the
// cards were opened, "-" they were closed. Everything that needs no answer of MATLAB, the cards
// opening and the mark of the chosen one, happens here, so it goes on during a calculation.
// Keys: Enter or the space bar opens and chooses, the arrows go from card to card, Escape closes.
function more(host, tell) {
  'use strict';
  var root = document.getElementById('pc');
  if (!root || root.classList.contains('whole')) { return; }
  var one = function (q) { return root.querySelector(q); };
  var cards = Array.prototype.slice.call(root.querySelectorAll('.card'));
  var many = root.classList.contains('many'), plain = root.classList.contains('plain'), locked = false;

  function chosen() { return cards.filter(function (c) { return c.getAttribute('aria-checked') === 'true'; })[0]; }
  function first(html) {                       // the first sentence says what the option is
    var end = html.search(/[.!?](\s|$)/);
    return end < 0 ? html : html.slice(0, end + 1);
  }
  function textOf(c) { return c.getAttribute('data-why'); }
  function list(x) { return x === undefined || x === null ? [] : [].concat(x); }
  function ruleOut(values, why) {              // on the card of each option ruled out: why
    cards.forEach(function (c) {
      var k = values.indexOf(c.getAttribute('data-value'));
      set(c.querySelector('.no'), k < 0 ? '' : why[k]);
    });
  }
  function set(el, s) { if (el.textContent !== s) { el.textContent = s; } }
  function mark(value) {
    cards.forEach(function (c) {
      var on = c.getAttribute('data-value') === value;
      c.setAttribute('aria-checked', on);
      c.tabIndex = on ? 0 : -1;
    });
    var c = chosen(), pic;
    if (!c && cards.length) { cards[0].tabIndex = 0; }
    root.classList.toggle('none', !c);
    set(one('.what'), !c ? root.getAttribute('data-none') :            // without cards to open: every word
      plain ? (textOf(c) + ' ' + root.getAttribute('data-note')).trim() : first(textOf(c)));
    set(one('.now .no'), c ? c.querySelector('.no').textContent : '');
    pic = c && c.querySelector('img');
    if (pic) { one('.face img').src = pic.src; one('.face').title = c.getAttribute('data-name'); }
    say(c);
  }
  function say(c) {                            // under a long list: the words of one option
    if (!many || !c) { return; }
    set(one('.said b'), c.getAttribute('data-name') + '. ');
    set(one('.said span'), textOf(c));
    set(one('.said.no'), c.querySelector('.no').textContent);
  }
  function open(on, focus) {
    if (root.classList.contains('stay')) { on = !locked; focus = false; }
    if (on === root.classList.contains('open')) { return; }
    root.classList.toggle('open', on);
    one('.turn').setAttribute('aria-expanded', on);
    tell();
    if (focus) { (on ? chosen() || cards[0] : one('.turn')).focus({ preventScroll: true }); }
  }
  function pick(c) {
    if (locked) { return; }
    mark(c.getAttribute('data-value'));
    open(false, true);
    host.sendEventToMATLAB('click', '=' + c.getAttribute('data-value'));
  }
  function turn(on) {
    if (locked && on) { return; }
    open(on, true);
    host.sendEventToMATLAB('click', on ? '+' : '-');
  }
  function act(target) {                       // a press or its key
    var c = target.closest('.card');
    if (c) { pick(c); } else if (target.closest('.face,.turn')) { turn(true); } else if (target.closest('.shut')) { turn(false); }
  }
  function move(key) {                         // the card the arrow leads to
    var at = cards.indexOf(document.activeElement), row = cards.filter(function (c) { return c.offsetTop === cards[0].offsetTop; }).length;
    var step = { ArrowRight: 1, ArrowLeft: -1, ArrowDown: row, ArrowUp: -row, Home: -at, End: cards.length - 1 - at }[key];
    if (step === undefined || at < 0) { return false; }
    if (cards[at + step]) { cards[at + step].focus(); cards[at + step].scrollIntoView({ block: 'nearest' }); }
    return true;
  }

  root.addEventListener('click', function (e) { act(e.target); });
  root.addEventListener('keydown', function (e) {
    if (e.key === 'Enter' || e.key === ' ') { act(e.target); } else if (e.key === 'Escape' && root.classList.contains('open')) {
      turn(false);
    } else if (!move(e.key)) { return; }
    e.preventDefault();
    e.stopPropagation();
  });
  if (many) {
    root.addEventListener('mouseover', function (e) { say(e.target.closest('.card')); });
    root.addEventListener('focusin', function (e) { say(e.target.closest('.card')); });
    one('.grid').addEventListener('mouseleave', function () { say(chosen()); });
  }
  function take() {
    var d = host.Data;
    if (!d) { mark(''); return; }
    locked = d.on === false;
    ruleOut(list(d.unfit), list(d.why));
    root.classList.toggle('off', locked);
    mark(String(d.value));
    open(d.open === true && !locked, false);
  }
  host.addEventListener('DataChanged', take);
  take();
}
