// MXB Facts: the little the pages need a script for. Every page reads in full without it; the script only filters, sorts,
// folds and remembers, and never draws a verdict mark, a cost or a score (those come from the feed, through the templates).
(function () {
  'use strict';
  var root = document.body.dataset.root || '';
  var store = {
    get: function (k, d) { try { var v = localStorage.getItem(k); return v === null ? d : JSON.parse(v); } catch { return d; } },
    set: function (k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch { /* private mode: it just isn't remembered */ } }
  };
  var $ = function (s, el) { return (el || document).querySelector(s); };
  var $$ = function (s, el) { return Array.prototype.slice.call((el || document).querySelectorAll(s)); };

  // Theme: System, Light, Dark in turn; System forgets the choice, so the page follows the computer again.
  var themes = ['system', 'light', 'dark'];
  function showTheme() {
    var t = store.get('theme-choice', 'system'), b = $('[data-theme-toggle]');
    if (t === 'system') { delete document.documentElement.dataset.theme; try { localStorage.removeItem('theme'); } catch { /* ignore */ } }
    else { document.documentElement.dataset.theme = t; try { localStorage.setItem('theme', t); } catch { /* ignore */ } }
    if (b) { b.dataset.t = t; b.title = 'Theme: ' + t[0].toUpperCase() + t.slice(1); b.setAttribute('aria-label', 'Colour theme: ' + t + '. Change it'); }
  }
  showTheme();

  // Compare: the cards picked, remembered between pages; the tools list and the Compare page share it.
  var picked = store.get('compare', []);
  var q = new URLSearchParams(location.search).get('c'), cmpShow = new URLSearchParams(location.search).get('show') === 'features' ? 'features' : '';
  if (q) { picked = q.split(',').filter(Boolean); store.set('compare', picked); }
  function showPicked() {
    $$('[data-cmp]').forEach(function (b) { b.checked = picked.indexOf(b.dataset.cmp) >= 0; });
    $$('[data-cmp-count]').forEach(function (n) { n.innerHTML = '<span class="vh">, picked: </span>' + picked.length; n.hidden = !picked.length; });
    var bar = $('#cmpbar'); if (bar) { bar.hidden = !picked.length; $('[data-cmp-n]', bar).textContent = picked.length; }
    var go = $('[data-cmp-go]'); if (go) go.href = root + 'compare/?c=' + picked.join(',');
    showCompare();
  }

  // The tools list: search, category, game and sort, all on the cards' own data; nothing is drawn here.
  // Where things stand (home page): folding it is remembered until its numbers change (data-key), when a new card opens it again.
  var sot = $('#sot');
  if (sot) sot.addEventListener('toggle', function () { store.set('sot', sot.open ? null : sot.dataset.key); });
  var grid = $('#tools-grid');
  var S = { q: '', cat: '', game: '', sort: 'date' };
  // The game and category filters live in the address too (?game=…&cat=…), so a tool page's path can link to them and a
  // filtered list can be shared. A value the list doesn't offer is ignored. A link to a category's label (#hud) opens the
  // list by category, where that label shows.
  if (grid) {
    var P = new URLSearchParams(location.search);
    if (P.get('q') && $('#q')) { S.q = P.get('q'); $('#q').value = S.q; }
    ['game', 'cat'].forEach(function (k) {
      var v = P.get(k), el = $('#' + k);
      if (v && el && Array.prototype.some.call(el.options, function (o) { return o.value === v; })) { S[k] = v; el.value = v; }
    });
    var hd = $$('.ghead', grid).some(function (h) { return '#' + h.id === location.hash; });
    if (hd && !S.cat) { S.cat = 'grouped'; $('#cat').value = 'grouped'; }
  }
  function keepFilters() {
    var P = new URLSearchParams();
    if (S.game) P.set('game', S.game);
    if (S.cat) P.set('cat', S.cat);
    var q = P.toString(); history.replaceState(null, '', location.pathname + (q ? '?' + q : '') + location.hash);
  }
  // Findings: what each tool's cards say, answer by answer (assets/find.json, written by the build from the feed's plain
  // words, an earlier release's answer only where it reads differently), fetched on the first word of three letters or more,
  // so the list loads as before. A tool whose own line (name, author, summary, category, games, tags) holds every word shows
  // as it always did, first; else each word it lacks, of three letters or more, must be in one answer, on its newest card or an
  // earlier one, and the card shows that answer's words under its summary, linked to its row, after the tools found by their
  // line. The words are the card's own; the script only picks which to show, and draws no verdict mark.
  var FIND = null, finding = false, waiting = false;
  function loadFind() {
    if (FIND || finding || !grid) return;
    finding = true;
    fetch(root + 'assets/find.json').then(function (r) { return r.ok ? r.json() : null; })
      .then(function (d) { finding = false; if (d) FIND = d; showTools(); }, function () { finding = false; showTools(); });
  }
  // The answers that hold the words the tool's own line lacks: [] when its line holds them all, null when nothing does. A short
  // word ("x", "dl") would be in nearly every answer, so only the tool's own line can hold it. While the answers are still on
  // their way, a tool that may be in them sets waiting, so the list doesn't say "no tool matches" before it knows.
  function findIn(c, words) {
    var rest = words.filter(function (w) { return c.dataset.search.indexOf(w) < 0; }), hits = [];
    if (!rest.length) return [];
    if (rest.some(function (w) { return w.length < 3; })) return null;
    if (!FIND) { if (finding) waiting = true; return null; }
    (FIND.tools[c.dataset.id] || []).forEach(function (r) {
      r[2].forEach(function (a) {
        var t = a[2].toLowerCase();
        if (rest.every(function (w) { return t.indexOf(w) >= 0; })) hits.push({ path: r[0], version: r[1], id: a[0], area: a[1], text: a[2], words: rest });
      });
    });
    // An earlier release's answer comes second when there is one, so a reader who remembers what an older version did sees it.
    var old = hits.findIndex(function (h) { return h.version; });
    if (old > 1) hits.splice(1, 0, hits.splice(old, 1)[0]);
    return hits.length ? hits : null;
  }
  var escRe = function (w) { return w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'); };
  // The words around the first match: from the start of its sentence when that is close, else a few words before it, and
  // never so far back or so short that the match itself is cut.
  function snippet(text, words) {
    var low = text.toLowerCase(), pos = words.map(function (w) { return low.indexOf(w); }).filter(function (i) { return i >= 0; });
    var at = Math.min.apply(null, pos), end = at + Math.max.apply(null, words.map(function (w) { return low.indexOf(w, at) === at ? w.length : 0; }));
    var dot = text.lastIndexOf('. ', at) + 2, sp = text.lastIndexOf(' ', at - 50) + 1;
    var from = at <= 60 ? 0 : (dot > 1 && at - dot <= 110 ? dot : Math.max(sp, at - 110));
    var to = Math.min(text.length, Math.max(from + 170, end));
    if (to < text.length && text.lastIndexOf(' ', to) >= end) to = text.lastIndexOf(' ', to);
    return { from: from, to: to };
  }
  // Up to two answers, the newest card's first, each as its question and area (one link to its row), the release when it is
  // an earlier one, and the words around the first match, the matches highlighted.
  function showFinds(c, hits) {
    var box = $('.finds', c); if (!box) return;
    box.textContent = ''; box.hidden = !hits.length;
    hits.slice(0, 2).forEach(function (h) {
      var p = document.createElement('p'), a = document.createElement('a'), m = document.createElement('span'), t = document.createElement('span');
      a.href = root + h.path + '#q-' + h.id; a.textContent = h.id;
      m.className = 'where'; m.textContent = FIND.areas[h.area] + (h.version ? ', earlier release ' + h.version : '');
      a.appendChild(m); p.appendChild(a);
      var w = snippet(h.text, h.words), re = new RegExp('(' + h.words.map(escRe).join('|') + ')', 'gi');
      if (w.from) t.appendChild(document.createTextNode('…'));
      h.text.slice(w.from, w.to).split(re).forEach(function (s, i) {
        if (!s) return;
        if (i % 2) { var k = document.createElement('mark'); k.textContent = s; t.appendChild(k); } else t.appendChild(document.createTextNode(s));
      });
      if (w.to < h.text.length) t.appendChild(document.createTextNode('…'));
      p.appendChild(t); box.appendChild(p);
    });
    if (hits.length > 2) {
      var more = document.createElement('p'); more.className = 'where';
      more.textContent = (hits.length - 2) + ' more ' + (hits.length === 3 ? 'answer says' : 'answers say') + ' it';
      box.appendChild(more);
    }
  }

  function showTools() {
    if (!grid) return;
    var cards = $$('.card', grid), words = S.q.trim().toLowerCase().split(/\s+/).filter(Boolean), n = 0, nf = 0;
    if (words.some(function (w) { return w.length >= 3; })) loadFind();
    waiting = false;
    cards.forEach(function (c) {
      var hits = [];
      var ok = (!S.cat || S.cat === 'grouped' || c.dataset.cat === S.cat) && (!S.game || c.dataset.game.split('|').indexOf(S.game) >= 0);
      if (ok) { hits = findIn(c, words); ok = hits !== null; }
      showFinds(c, hits || []);
      c.dataset.found = ok && hits.length ? '1' : '';
      c.hidden = !ok; if (ok) n++; if (ok && hits.length) nf++;
    });
    // The day a tool's newest card was analysed, then, for one day, when that card was published.
    var when = function (c) { return c.dataset.date + ' ' + c.dataset.added; };
    var num = function (c) { return c.dataset.score === '' ? -1 : +c.dataset.score; };
    var by = {
      name: function (a, b) { return a.dataset.name.localeCompare(b.dataset.name); },
      score: function (a, b) { return num(b) - num(a) || by.name(a, b); },
      'score-lo': function (a, b) { return (num(a) < 0) - (num(b) < 0) || num(a) - num(b) || by.name(a, b); },
      date: function (a, b) { return when(b).localeCompare(when(a)) || by.name(a, b); }
    };
    // Each category keeps its label; the sort orders the tools under it, and a label with none shown hides. The categories
    // keep the category filter's order (data-i), except under "Newest analysis", which puts the one with the newest card first.
    // "All, one list", as the list opens, hides the labels, and the sort orders the whole list as one group.
    var one = !S.cat, fhead = $('#found-in'), byLine = false;
    if (fhead) fhead.hidden = true;
    grid.classList.toggle('flat', one);
    var heads = one ? [null] : $$('.ghead', grid);
    $$('.ghead', grid).forEach(function (h) { h.hidden = true; });
    var groups = heads.map(function (h) {
      // Tools whose own line holds the words come first; those found only in what their cards say follow, so a search for a
      // name or a tag reads as it always did.
      var g = cards.filter(function (c) { return !h || c.dataset.cat === h.dataset.cat; })
        .sort(function (a, b) { return (a.dataset.found === '1') - (b.dataset.found === '1') || by[S.sort](a, b); });
      return { h: h, g: g, newest: g.reduce(function (m, c) { return when(c) > m ? when(c) : m; }, '') };
    }).sort(function (a, b) {
      return (S.sort === 'date' ? b.newest.localeCompare(a.newest) : 0) || a.h.dataset.i - b.h.dataset.i;
    });
    groups.forEach(function (x) {
      if (x.h) { grid.appendChild(x.h); x.h.hidden = !x.g.some(function (c) { return !c.hidden; }); }
      x.g.forEach(function (c) {
        // In one list, a label above the first tool found only in its cards, where tools found by their own line come before it
        // (by category, the category labels already part them).
        if (one && fhead && c.dataset.found === '1' && fhead.hidden && byLine) { fhead.hidden = false; grid.appendChild(fhead); }
        if (!c.hidden && c.dataset.found !== '1') byLine = true;
        grid.appendChild(c);
      });
    });
    $('#count').textContent = n + ' of ' + cards.length + ' tools' + (nf ? ', ' + nf + ' by what ' + (nf === 1 ? 'its card says' : 'their cards say') : '') +
      (waiting ? ', looking in what the cards say' : '');
    // Clear, like Compare's, keeps its place; it is off, and the page shows only the newest five (.idle), while the list is as
    // it opened.
    var opened = !S.q && !S.cat && !S.game && !S.all && S.sort === 'date';
    $('#clear').disabled = opened;
    document.documentElement.classList.toggle('idle', opened);
    $('#none').hidden = n > 0 || waiting || opened;
  }

  // Compare: show the picked columns, and with "Show only differences" only the rows where they differ.
  function showCompare() {
    var t = $('#cmp'); if (!t) return;
    t.classList.remove('all');
    var on = picked.slice();
    $$('[data-c]', t).forEach(function (c) { c.classList.toggle('on', on.indexOf(c.dataset.c) >= 0); });
    var diff = $('#diff') && $('#diff').checked;
    $$('tbody tr', t).forEach(function (r) {
      if (r.classList.contains('grp')) return;
      var ks = $$('td.on', r).map(function (c) { return c.dataset.k; });
      r.classList.toggle('same', diff && ks.length > 1 && ks.every(function (k) { return k === ks[0]; }));
    });
    // A tool's earlier releases open in the picker when one of them is picked (a shared ?c= link), as "+N earlier" opens them.
    $$('.tchips').forEach(function (g) {
      var m = $('[data-more]', g);
      if (!m || m.getAttribute('aria-expanded') === 'true' || !$('label[hidden] input:checked', g)) return;
      $$('.chip[hidden]', g).forEach(function (x) { x.dataset.extra = '1'; x.hidden = false; });
      m.setAttribute('aria-expanded', 'true'); m.firstChild.textContent = 'Fewer';
    });
    // The hint keeps its line whatever is picked (only its words change), so the picker and the table never jump.
    var hint = $('[data-cmp-hint]');
    if (hint) { hint.dataset.none = hint.dataset.none || hint.textContent; hint.textContent = on.length >= 2 ? hint.dataset.some : hint.dataset.none; }
    $$('.cmptools [data-cmp-clear]').forEach(function (b) { b.disabled = !on.length; });
    var lab = $('[data-cmp-n-label]'); if (lab) lab.textContent = on.length ? '· ' + on.length + ' picked' : '';
    // One table at a time, the scores and answers or the features, as the switch above them says.
    var few = on.length < 2, feat = cmpShow === 'features';
    $$('#show [data-show]').forEach(function (b) { b.disabled = few; b.setAttribute('aria-pressed', b.dataset.show === cmpShow); });
    t.hidden = t.parentNode.hidden = few || feat; $('#cmp-note').hidden = feat; showOffer(!few && feat ? on : [], diff);
    // With tools already picked (a shared ?c= link, or picks from the tools list), the picker starts folded so the table shows first.
    var pk = $('#picker'); if (pk && !pk.dataset.seen) { pk.dataset.seen = '1'; if (on.length >= 2) pk.open = false; }
  }

  function keepCompare() {
    var a = []; if (picked.length) a.push('c=' + picked.join(',')); if (cmpShow) a.push('show=' + cmpShow);
    history.replaceState(null, '', location.pathname + (a.length ? '?' + a.join('&') : ''));
  }

  // What the picked tools offer, in a table of its own in place of the answers (compare.html): one column per tool, whichever of its
  // releases is picked, and a row per feature one of them has.
  var offer = $('#offer'), offers = offer && JSON.parse($('#offer-data').textContent);
  function showOffer(on, diff) {
    if (!offer) return;
    var cols = [];
    $$('#cmp thead [data-c]').forEach(function (h) {
      var t = offers.same[h.dataset.t] || h.dataset.t;
      if (on.indexOf(h.dataset.c) >= 0 && !cols.some(function (c) { return c.id === t; })) cols.push({ id: t, a: $('a', h) });
    });
    offer.hidden = !cols.length;
    var head = $('thead', offer), body = $('tbody', offer); head.textContent = body.textContent = '';
    if (offer.hidden) return;
    var add = function (to, tag, text, cls) { var e = document.createElement(tag); if (text) e.textContent = text; if (cls) e.className = cls; to.appendChild(e); return e; };
    var hr = add(head, 'tr'), h0 = add(hr, 'th'); h0.scope = 'col'; add(h0, 'span', 'Feature', 'vh');
    cols.forEach(function (c) { var h = add(hr, 'th'); h.scope = 'col'; add(h, 'a', c.a.textContent).href = root + 'features/?tool=' + c.id; });
    offers.groups.forEach(function (g) {
      var rows = g[1].filter(function (x) { var n = cols.filter(function (c) { return x[2][c.id]; }).length; return n && !(diff && cols.length > 1 && n === cols.length); });
      if (!rows.length) return;
      var gr = add(add(body, 'tr', '', 'grp'), 'th'); add(gr, 'span', g[0]); gr.scope = 'colgroup'; gr.colSpan = cols.length + 1;
      rows.forEach(function (x) {
        var r = add(body, 'tr'), h = add(r, 'th', x[0]); h.scope = 'row'; h.title = x[1];
        cols.forEach(function (c) {
          var d = add(r, 'td'), v = x[2][c.id];
          if (!v) { add(d, 'span', '\u2013', 'muted').setAttribute('aria-hidden', 'true'); add(d, 'span', 'Not listed', 'vh'); return; }
          var y = add(d, 'span', '', 'offers'); add(y, 'span', '', 'yes'); add(y, 'span', 'Listed', 'vh');
          if (v.length) add(y, 'span', v.join(' + ') + ' only', 'muted');
        });
      });
    });
    if (!body.firstChild) { var none = add(add(body, 'tr'), 'td', 'These tools are listed under the same features.', 'muted'); none.colSpan = cols.length + 1; }
  }

  // Tools by feature: a feature shows when its own words or one of its tools hold the search, with every tool the filters leave,
  // so searching a tool's name shows its alternatives beside it (its own tile outlined). The search and the filters live in the
  // address, as the tools list's do.
  var feats = $('#features'), F = { q: '', tool: '', game: '', source: '', price: '' };
  function fits(el) { return (!F.tool || el.dataset.tool === F.tool) && (!F.game || el.dataset.game.split('|').indexOf(F.game) >= 0) && (!F.source || el.dataset.source === F.source) && (!F.price || el.dataset.price === F.price); }
  function some(left, of, word) { return (left < of ? left + ' of ' : '') + of + ' ' + word + (of === 1 ? '' : 's'); }
  function showFeatures() {
    var q = F.q.trim().toLowerCase(), n = 0, all = $$('.feat', feats);
    all.forEach(function (f) {
      var own = f.dataset.search.indexOf(q) >= 0, hit = false, left = 0;
      $$('li', f).forEach(function (li) {
        var named = q && li.dataset.name.indexOf(q) >= 0;
        var ok = fits(li);
        li.hidden = !ok; li.classList.toggle('hit', !!named);
        if (named) hit = true;
        if (ok) left++;
      });
      f.hidden = !left || !(own || hit); if (!f.hidden) n++;
      $$('[data-f="' + f.id + '"]', feats).forEach(function (c) { c.hidden = f.hidden; });
    });
    // The grid of a group follows its list: a tick stays while the tool has the feature for the game picked, a tool's row
    // while the filters leave it and it has a tick in a column that shows.
    $$('td.c[data-game]', feats).forEach(function (c) { c.classList.toggle('off', !!F.game && c.dataset.game.split('|').indexOf(F.game) < 0); });
    $$('.fg tbody tr', feats).forEach(function (r) {
      r.classList.toggle('hit', !!q && r.dataset.name.indexOf(q) >= 0);
      r.hidden = !fits(r) || !$$('td.c:not([hidden]):not(.off) .yes', r).length;
    });
    var opened = !F.q && !F.tool && !F.game && !F.source && !F.price;
    // A group with nothing left hides, its counts say how many tools (each once) and features are left, and a search or a filter opens the ones that stay.
    $$('.fw', feats).forEach(function (g) {
      var of = $$('.feat', g).length, left = $$('.feat:not([hidden])', g).length, rows = $$('.fg tbody tr', g), tools = rows.filter(function (r) { return !r.hidden; }).length;
      g.hidden = !left; if (!opened) $('details', g).open = true;
      $('.sumr .muted', g).textContent = F.tool ? some(left, left, 'feature') : some(tools, rows.length, 'tool') + ' · ' + some(left, of, 'feature');
    });
    // One tool alone: what it offers, group by group, and the way to its facts. Its game, source and price are its own, so
    // those filters hide, and so does the key, as no icon shows.
    var one = $('#fone'), tool = F.tool && $('#ftool').selectedOptions[0].textContent;
    feats.classList.toggle('one', !!F.tool); one.hidden = !F.tool;
    if (F.tool) { one.firstChild.textContent = 'The facts about ' + tool; one.firstChild.href = root + F.tool + '/'; }
    $$('#fgame, #fsource, #fprice, #ffree, .fkey, .gnote').forEach(function (e) { e.hidden = !!F.tool; });
    $('#fcount').textContent = F.tool ? tool + ': ' + n + (n === 1 ? ' feature' : ' features') : opened ? all.length + ' features' : n + ' of ' + all.length + ' features';
    $('#fclear').disabled = opened; $('#fnone').hidden = n > 0;
  }
  function keepFeatures() {
    var P = new URLSearchParams();
    Object.keys(F).forEach(function (k) { if (F[k]) P.set(k, F[k]); });
    var q = P.toString(); history.replaceState(null, '', location.pathname + (q ? '?' + q : '') + location.hash);
  }
  function rest() { if (F.tool) ['game', 'source', 'price'].forEach(function (k) { F[k] = ''; $('#f' + k).value = ''; }); }
  if (feats) {
    var FP = new URLSearchParams(location.search);
    Object.keys(F).forEach(function (k) {
      var el = $('#f' + k), v = FP.get(k);
      if (v) { el.value = v; if (el.value === v) F[k] = v; else el.value = ''; }
      el.addEventListener('input', function () { F[k] = el.value; rest(); keepFeatures(); showFeatures(); });
    });
    rest();
    $('#fclear').addEventListener('click', function () {
      Object.keys(F).forEach(function (k) { F[k] = ''; $('#f' + k).value = ''; });
      keepFeatures(); showFeatures(); $('#fq').focus();
    });
    showFeatures();
  }

  // The phone's menu: the button opens and closes the site's links; Escape closes them and goes back to it.
  var menu = $('.menu');
  function setMenu(open) { menu.setAttribute('aria-expanded', String(open)); $('#nav').classList.toggle('open', open); }
  menu.addEventListener('click', function () { setMenu(menu.getAttribute('aria-expanded') !== 'true'); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && menu.getAttribute('aria-expanded') === 'true') { setMenu(false); menu.focus(); } });

  // The 404 page: name the tool or release the address asks for (/<tool>/<version>/, or a badge's /badge/<tool>/<version>.svg).
  var nf = $('#nf-data');
  if (nf) {
    var known = JSON.parse(nf.textContent), seg = location.pathname.slice(root.length).split('/').filter(Boolean);
    // A badge's address: /badge/<tool>/<version><style>.svg or .json, with only the site's own styles stripped.
    if (seg[0] === 'badge') seg = [seg[1], (seg[2] || '').replace(/(-flat-square|-for-the-badge|-score|-areas)?\.svg$|\.json$/, '')];
    var own = function (o, k) { return Object.prototype.hasOwnProperty.call(o, k) ? o[k] : null; };
    // The site's own folders aren't tools, and a version is named only when it looks like one: a digit first, or v and a digit.
    var folders = ['api', 'assets', 'authors', 'badge', 'cards', 'compare', 'features', 'how', 'preview'];
    var tool = seg[0] && folders.indexOf(seg[0]) < 0 ? own(known, seg[0]) : null;
    var ver = /^[vV]?\d[A-Za-z0-9._+-]{0,40}$/.test(seg[1] || '') ? seg[1] : '';
    var bare = /^[vV]\d/.test(ver) ? ver.slice(1) : ver, has = tool && ver ? own(tool.versions, ver) || own(tool.versions, bare) : null;
    var el = function (tag, text, href) { var e = document.createElement(tag); e.textContent = text; if (href) e.href = href; return e; };
    var title = $('#nf-title'), text = $('#nf-text'), links = $('#nf-links'), first = links.firstElementChild;
    var add = function (t, href) { var li = document.createElement('li'); li.appendChild(el('a', t, href)); links.insertBefore(li, first); };
    if (has) {
      var v = own(tool.versions, ver) ? ver : bare;
      title.textContent = tool.name + ' ' + v + ' has a card';
      text.textContent = 'The card for ' + tool.name + ' ' + v + ' is at another address.';
      add('Open ' + tool.name + ' ' + v, root + has);
    } else if (tool && ver) {
      title.textContent = tool.name + ' ' + ver + ' has no card yet';
      text.textContent = 'MXB Facts hasn\'t analysed ' + tool.name + ' ' + ver + '. Its newest card is for ' + tool.newest + '. For a newer release, you can request a re-check.';
      add('Open ' + tool.name + ' ' + tool.newest, root + tool.versions[tool.newest]);
    } else if (seg[0] && !tool && folders.indexOf(seg[0]) < 0 && /^[a-z0-9][a-z0-9-]{0,60}$/.test(seg[0])) {
      title.textContent = 'No card for \u201c' + seg[0] + '\u201d yet';
      text.textContent = 'MXB Facts has no card for a tool at this address. Search the tools list, or request the tool.';
      add('Search the tools for \u201c' + seg[0] + '\u201d', root + '?q=' + encodeURIComponent(seg[0].replace(/-/g, ' ')));
    }
  }

  // One status line for the page (in base.html): what a copy did is read out to screen readers too.
  function announce(w) { var s = $('#say'); if (s) { s.textContent = ''; setTimeout(function () { s.textContent = w; }, 50); } }

  // A link to an answer, a limit or an area opens the fold it sits in.
  function openTarget() {
    var id; try { id = decodeURIComponent(location.hash.slice(1)); } catch { return; } if (!id) return;
    var el = document.getElementById(id);
    // An address from the old one-page site (#<tool>, #<card>, #compare ...) goes to its page now.
    if (!el) {
      var a = $('#addresses'), map = a ? JSON.parse(a.textContent) : {};
      var old = { compare: 'compare/', authors: 'authors/', rules: 'how/#rules', prompt: 'how/#prompt', scores: 'how/#scores' };
      var own = function (o) { return Object.prototype.hasOwnProperty.call(o, id) ? o[id] : null; };
      var to = own(map) || own(old);
      if (to) location.replace(root + to);
      return;
    }
    for (var d = el.closest('details'); d; d = d.parentElement && d.parentElement.closest('details')) d.open = true;
    if (el.tagName === 'DETAILS') el.open = true;
    // A feature's own row hides where the grid shows: its group stands in for it.
    if (el.matches('.feat') && !el.getClientRects().length) el = el.closest('details');
    el.scrollIntoView({ block: 'start' });
  }

  document.addEventListener('click', function (e) {
    var t = e.target;
    if (t.closest('[data-theme-toggle]')) { var c = store.get('theme-choice', 'system'); store.set('theme-choice', themes[(themes.indexOf(c) + 1) % 3]); showTheme(); return; }
    var m = t.closest('[data-more]');
    if (m) {
      var open = m.getAttribute('aria-expanded') !== 'true';
      $$('.tag[data-extra], .tag[hidden], .chip[data-extra], .chip[hidden]', m.parentNode).forEach(function (x) { x.dataset.extra = '1'; x.hidden = !open; });
      m.setAttribute('aria-expanded', String(open));
      m.firstChild.textContent = open ? 'Fewer' : m.dataset.label;
      return;
    }
    if (t.id === 'clear') { clearTools(); return; }
    if (t.id === 'all') { S.all = true; showTools(); var a = $('#tools-grid > .card:nth-of-type(6) h3 a'); if (a) a.focus({ preventScroll: true }); return; }
    var sh = t.closest('#show [data-show]');
    if (sh) { cmpShow = sh.dataset.show; keepCompare(); showCompare(); return; }
    if (t.closest('[data-cmp-clear]')) {
      picked = []; store.set('compare', picked); showPicked();
      if ($('#cmp')) { keepCompare(); $('#picker').open = true; }  // back to picking
      return;
    }
    // A link to a section or an answer: it puts its address in the address bar and copies it, and leaves the page as it is
    // (a fold stays open or closed; it opens when someone follows the link).
    var anc = t.closest('a.anc, .row a.id');
    if (anc) {
      e.preventDefault();
      history.replaceState(null, '', anc.getAttribute('href'));
      var url = location.href, was = anc.title;
      if (navigator.clipboard) navigator.clipboard.writeText(url).then(function () {
        anc.classList.add('done'); anc.title = 'Link copied'; announce('Link copied');
        setTimeout(function () { anc.classList.remove('done'); anc.title = was; }, 1500);
      }, function () { /* the address bar still shows the link */ });
      return;
    }
    var cp = t.closest('[data-copy]');
    if (cp) {
      var src = document.getElementById(cp.dataset.copy), text = src.textContent;
      // The button is an icon; its words (for screen readers and the tooltip) say what happened, and a tick shows it copied.
      var say = function (w) {
        cp.firstChild.textContent = w; cp.title = w; cp.classList.toggle('done', w === 'Copied'); announce(w);
        clearTimeout(cp.reset); cp.reset = setTimeout(function () { cp.firstChild.textContent = 'Copy'; cp.title = 'Copy'; cp.classList.remove('done'); }, 1500);
      };
      var sel = function () { var r = document.createRange(); r.selectNodeContents(src); var s = getSelection(); s.removeAllRanges(); s.addRange(r); say('Selected: press Ctrl+C'); };
      if (navigator.clipboard) navigator.clipboard.writeText(text).then(function () { say('Copied'); }, sel); else sel();
    }
  });
  // Clear puts the search, the filters and the sort back as the list opened, and takes the filters out of the address.
  function clearTools() {
    S = { q: '', cat: '', game: '', sort: 'date' };
    ['q', 'cat', 'game', 'sort'].forEach(function (k) { $('#' + k).value = S[k]; });
    keepFilters(); showTools(); $('#q').focus();
  }
  document.addEventListener('input', function (e) { if (e.target.id === 'q') { S.q = e.target.value; showTools(); } });
  document.addEventListener('change', function (e) {
    var t = e.target;
    if (t.id === 'sort') { S.sort = t.value; showTools(); }
    else if (t.id === 'game') { S.game = t.value; keepFilters(); showTools(); }
    else if (t.id === 'cat') { S.cat = t.value; keepFilters(); showTools(); }
    else if (t.id === 'diff') showCompare();
    else if (t.dataset.cmp) {
      picked = t.checked ? picked.concat([t.dataset.cmp]).filter(function (x, i, a) { return a.indexOf(x) === i; }) : picked.filter(function (x) { return x !== t.dataset.cmp; });
      store.set('compare', picked); showPicked();
      if ($('#cmp')) keepCompare();
    }
  });
  // A table too wide for the screen scrolls sideways; that one becomes a named stop for the keyboard so it can be scrolled
  // without a mouse (WCAG 2.1.1). Checked whenever a table or its frame changes size: a fold opening, fonts arriving, a resize.
  function scrollable(w) {
    if (w.scrollWidth > w.clientWidth + 1) { w.tabIndex = 0; w.setAttribute('role', 'region'); w.setAttribute('aria-label', 'Table, scrolls sideways'); }
    else { w.removeAttribute('tabindex'); w.removeAttribute('role'); w.removeAttribute('aria-label'); }
  }
  if (window.ResizeObserver) {
    // The site's header sticks from 760 px wide; what sticks below it (the Compare table's head) needs its height.
    var top = $('.top'), rt = document.documentElement;
    if (top) new ResizeObserver(function () { rt.style.setProperty('--top-h', getComputedStyle(top).position === 'sticky' ? top.offsetHeight + 'px' : '0px'); }).observe(top);
    // The Compare table sticks its head only while it fits its frame; wider, the frame scrolls sideways (.wide).
    var ctw = $('.ctw');
    if (ctw) { var cro = new ResizeObserver(function () { ctw.classList.toggle('wide', ctw.firstElementChild.offsetWidth > ctw.clientWidth + 1); }); cro.observe(ctw); cro.observe(ctw.firstElementChild); }

    var ro = new ResizeObserver(function (es) { es.forEach(function (e) { scrollable(e.target.closest('.tw')); }); });
    $$('.tw').forEach(function (w) { ro.observe(w); if (w.firstElementChild) ro.observe(w.firstElementChild); });
  }
  // A tool page: its name and score show in the sticky header while its own title is out of sight.
  var here = $('[data-here]'), h1 = $('.thead h1');
  if (here && h1 && window.IntersectionObserver) {
    new IntersectionObserver(function (es) { here.hidden = es[0].isIntersecting || es[0].boundingClientRect.top > 0; }).observe(h1);
  }
  // Motion, unless the reader asks for less: the score bars fill in once as each comes into view, and the home page's big
  // wordmark plays its badge check once (the box pops in, then the check is cut). Without the script both are simply drawn,
  // and so are they when the script arrives after the head script's three seconds have shown them (.motion already gone).
  if (document.documentElement.classList.contains('motion')) {
    if (window.IntersectionObserver) {
      var bo = new IntersectionObserver(function (es) {
        es.forEach(function (e) {
          if (!e.isIntersecting) return;
          var i = e.target.firstElementChild; bo.unobserve(e.target);
          setTimeout(function () { i.style.width = i.dataset.w; }, 80);
        });
      }, { threshold: .6 });
      $$('.bar').forEach(function (b) {
        var i = b.firstElementChild; if (!i) return;
        i.dataset.w = i.style.width; i.style.width = '0%'; b.classList.add('fill'); bo.observe(b);
      });
    }
    $$('.hlogo animate, .hlogo animateTransform').forEach(function (a) { try { a.beginElement(); } catch { /* no SMIL: it stays drawn */ } });
  }
  document.documentElement.classList.remove('motion');  // started: what the head script hid until now can show
  window.addEventListener('hashchange', openTarget);
  showPicked(); showTools(); openTarget();
})();
