/* Ta'allam deck engine. Vanilla JS, no libraries, works from file://.
   Slides register into window.TAALLAM_SLIDES before this file runs. */
(function () {
  'use strict';

  var W = 1600, H = 900, TOTAL_MIN = 11;
  var doc = document, root = doc.documentElement;
  var T = window.TAALLAM = window.TAALLAM || {};
  T.icon = function (name) { return (window.ICONS && window.ICONS[name]) || ''; };

  /* ---------- flags ---------------------------------------------------- */

  var query = String(location.search) + String(location.hash);
  var STATIC = /[?&#]static\b/.test(query);
  var FORCE_MOTION = /[?&#]motion\b/.test(query);
  var REDUCED = !FORCE_MOTION && !!(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);
  var STILL = STATIC || REDUCED;
  var CAN_ANIMATE = typeof Element !== 'undefined' && !!Element.prototype.animate;
  if (STATIC) root.classList.add('static');
  if (STILL) root.classList.add('still');
  T.static = STATIC;
  T.still = STILL;

  var stage = doc.getElementById('stage');
  if (!stage) return;

  /* ---------- helpers -------------------------------------------------- */

  function esc(s) {
    return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  }
  function clamp(v, a, b) { return v < a ? a : v > b ? b : v; }
  function bezier(x1, y1, x2, y2) {
    return function (x) {
      if (x <= 0) return 0;
      if (x >= 1) return 1;
      var t = x, i, u, cx, d;
      for (i = 0; i < 10; i++) {
        u = 1 - t;
        cx = 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t - x;
        if (Math.abs(cx) < 1e-4) break;
        d = 3 * u * u * x1 + 6 * u * t * (x2 - x1) + 3 * t * t * (1 - x2);
        t = clamp(t - cx / (Math.abs(d) < 1e-6 ? 1e-6 : d), 0, 1);
      }
      u = 1 - t;
      return 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t;
    };
  }
  function safeCall(fn, ctx, arg) {
    if (typeof fn !== 'function') return;
    try { fn.call(ctx, arg); } catch (e) { if (window.console) console.warn('[deck] slide hook failed:', e); }
  }
  function nowMs() { return performance.now(); }

  var WIPE_MS = 880, WIPE_EASE = 'cubic-bezier(.76,0,.24,1)', wipeEase = bezier(0.76, 0, 0.24, 1);
  var FADE_MS = 620;

  /* ---------- saved text edits ---------------------------------------- */
  /* Map of "<slideId>::<child-index path>" -> sanitised innerHTML.
     js/edits.js (window.TAALLAM_EDITS) first, localStorage on top. */

  var EDIT_KEY = 'taallam-edits-v1';
  var XHTML = 'http://www.w3.org/1999/xhtml';
  var fileEdits = {}, localEdits = {}, units = [], editing = false;
  (function () {
    var k, src = window.TAALLAM_EDITS;
    if (src && typeof src === 'object') for (k in src) if (own(src, k) && typeof src[k] === 'string') fileEdits[k] = sanitize(src[k]);
    try {
      var raw = window.localStorage.getItem(EDIT_KEY), obj = raw ? JSON.parse(raw) : null;
      if (obj && typeof obj === 'object') for (k in obj) if (own(obj, k) && typeof obj[k] === 'string') localEdits[k] = sanitize(obj[k]);
    } catch (e) { /* storage unavailable: edits last for this session only */ }
  })();
  function own(o, k) { return Object.prototype.hasOwnProperty.call(o, k); }
  function saveLocal() {
    try {
      var any = false, k;
      for (k in localEdits) if (own(localEdits, k)) { any = true; break; }
      if (any) window.localStorage.setItem(EDIT_KEY, JSON.stringify(localEdits));
      else window.localStorage.removeItem(EDIT_KEY);
    } catch (e) { /* ignore */ }
  }
  function mergedEdits() {
    var out = {}, k;
    for (k in fileEdits) if (own(fileEdits, k)) out[k] = fileEdits[k];
    for (k in localEdits) if (own(localEdits, k)) out[k] = localEdits[k];
    return out;
  }

  /* Only text, <span class="accent">, <b>, <strong> and <br> survive. */
  var DROP = { SCRIPT: 1, STYLE: 1, IFRAME: 1, OBJECT: 1, EMBED: 1, TEMPLATE: 1, NOSCRIPT: 1, TEXTAREA: 1, TITLE: 1, SELECT: 1 };
  function sanNode(node) {
    var out = '', c = node.firstChild, tn;
    for (; c; c = c.nextSibling) {
      if (c.nodeType === 3) out += esc(c.data);
      else if (c.nodeType === 1) {
        tn = String(c.tagName).toUpperCase();
        if (c.namespaceURI !== XHTML || DROP[tn]) continue;
        if (tn === 'BR') out += '<br>';
        else if (tn === 'B') out += '<b>' + sanNode(c) + '</b>';
        else if (tn === 'STRONG') out += '<strong>' + sanNode(c) + '</strong>';
        else if (tn === 'SPAN' && c.classList.contains('accent')) out += '<span class="accent">' + sanNode(c) + '</span>';
        else out += sanNode(c);
      }
    }
    return out;
  }
  function sanitize(html) {
    var tpl = doc.createElement('template');
    tpl.innerHTML = String(html == null ? '' : html);
    return sanNode(tpl.content || tpl);
  }
  function plainOf(html) {
    var tpl = doc.createElement('template');
    tpl.innerHTML = String(html == null ? '' : html);
    return (tpl.content || tpl).textContent || '';
  }

  /* Which elements are one editable piece of text. Runs on the pristine slide markup. */
  var PHRASE = { SPAN: 1, B: 1, STRONG: 1, I: 1, EM: 1, U: 1, BR: 1 };
  var SPLIT = { letters: 1, words: 1, lines: 1 };
  function edSkip(el) {
    var tn = String(el.tagName).toUpperCase();
    return el.namespaceURI !== XHTML || tn === 'IMG' || tn === 'CANVAS' || tn === 'STYLE' || tn === 'SCRIPT' ||
      el.classList.contains('ico') || el.classList.contains('logo-hero') || el.classList.contains('corner-logo');
  }
  function hasOwnText(el) {
    for (var c = el.firstChild; c; c = c.nextSibling) if (c.nodeType === 3 && /\S/.test(c.data)) return true;
    return false;
  }
  function phraseOnly(el) {
    for (var c = el.firstElementChild; c; c = c.nextElementSibling) {
      if (c.namespaceURI !== XHTML || !PHRASE[c.tagName] || c.classList.contains('count') || c.classList.contains('ico')) return false;
      if (!phraseOnly(c)) return false;
    }
    return true;
  }
  /* <span>word</span> <span>word</span> ... or one span per letter, all of one class */
  function wordSpans(el) {
    var k = el.children, i, letters = true;
    if (k.length < 2 || hasOwnText(el)) return null;
    for (i = 0; i < k.length; i++) {
      var t = k[i].textContent;
      if (k[i].tagName !== 'SPAN' || k[i].className !== k[0].className || k[i].children.length || !t || /\s/.test(t)) return null;
      if (t.length !== 1) letters = false;
    }
    if (el.childNodes.length !== k.length) letters = false;
    return { mode: letters ? 'letters' : 'words', cls: k[0].className, idx: /--i\s*:/.test(k[0].getAttribute('style') || '') };
  }
  function lineSpans(el) {
    var k = el.children, i, w = null;
    if (!k.length || hasOwnText(el)) return null;
    for (i = 0; i < k.length; i++) {
      if (k[i].tagName !== 'SPAN' || k[i].className !== k[0].className) return null;
      var ws = wordSpans(k[i]);
      if (!ws || ws.mode !== 'words') return null;
      w = w || ws;
    }
    return { mode: 'lines', cls: k[0].className, w: w };
  }
  function flatOf(u) {
    var el = u.el, k = el.children, out = [], i, j;
    if (u.type === 'letters') return esc((el.textContent || '').replace(/\u00a0/g, ' '));
    if (u.type === 'words') { for (i = 0; i < k.length; i++) out.push(esc(k[i].textContent)); return out.join(' '); }
    for (i = 0; i < k.length; i++) {
      var ws = [];
      for (j = 0; j < k[i].children.length; j++) ws.push(esc(k[i].children[j].textContent));
      out.push(ws.join(' '));
    }
    return out.join('<br>');
  }
  function addUnit(sid, el, path, type, sp) {
    var u = { el: el, sid: sid, key: sid + '::' + path.join('.'), type: type, sp: sp || null, orig: el.innerHTML, base: '', dirty: false };
    if (type === 'count') {
      u.attrs = { to: el.getAttribute('data-count-to'), pre: el.getAttribute('data-prefix'), suf: el.getAttribute('data-suffix') };
      u.base = esc((el.textContent || '').trim());
    } else if (SPLIT[type]) {
      u.base = flatOf(u);
      var par = el.parentNode;
      if (type === 'letters' && par && par.getAttribute && par.getAttribute('aria-label') === el.textContent) u.aria = par;
    } else {
      u.base = trimBr(sanitize(u.orig));
    }
    el._edU = u;
    units.push(u);
  }
  function trimBr(h) { return h.replace(/(?:<br>|\n)+$/, ''); }
  function discover(sid, el, path) {
    if (edSkip(el)) return;
    var sp, i;
    if ((sp = lineSpans(el))) { addUnit(sid, el, path, 'lines', sp); return; }
    if ((sp = wordSpans(el))) { addUnit(sid, el, path, sp.mode, sp); return; }
    if (el.classList.contains('count')) { addUnit(sid, el, path, 'count'); return; }
    if (hasOwnText(el)) {
      if (phraseOnly(el)) { addUnit(sid, el, path, 'html'); return; }
      /* loose text beside a block or a counter: give each run its own plain span */
      var nodes = [].slice.call(el.childNodes);
      for (i = 0; i < nodes.length; i++) {
        if (nodes[i].nodeType === 3 && /\S/.test(nodes[i].data)) {
          var wrap = doc.createElement('span');
          wrap.className = 'ed-t';
          el.insertBefore(wrap, nodes[i]);
          wrap.appendChild(nodes[i]);
        }
      }
    }
    var kids = [].slice.call(el.children);
    for (i = 0; i < kids.length; i++) discover(sid, kids[i], path.concat(i));
  }

  function spanTag(cls, i, withIdx, text) {
    return '<span' + (cls ? ' class="' + cls + '"' : '') + (withIdx ? ' style="--i:' + i + '"' : '') + '>' + text + '</span>';
  }
  function wordsHTML(text, sp, start) {
    var ws = text.split(/\s+/).filter(Boolean);
    return { n: ws.length, html: ws.map(function (w, i) { return spanTag(sp.cls, start + i, sp.idx, esc(w)); }).join(' ') };
  }
  /* Put a value (or, with null, the original markup) into a unit. */
  function applyUnit(u, val) {
    var el = u.el, text, i;
    if (u.type === 'count') {
      delete el._tl;
      el._run = false;
      if (val == null) {
        setAttr(el, 'data-count-to', u.attrs.to); setAttr(el, 'data-prefix', u.attrs.pre); setAttr(el, 'data-suffix', u.attrs.suf);
        el.removeAttribute('data-count-off');
        el.innerHTML = u.orig;
        return;
      }
      text = plainOf(val).trim();
      var pre = u.attrs.pre || '', suf = u.attrs.suf || '', body = text;
      var hasPre = !!pre && body.indexOf(pre) === 0;
      if (hasPre) body = body.slice(pre.length);
      var hasSuf = !!suf && body.length >= suf.length && body.slice(-suf.length) === suf;
      if (hasSuf) body = body.slice(0, body.length - suf.length);
      body = body.trim();
      if (/^\d[\d,]*(\.\d+)?$/.test(body)) {
        el.setAttribute('data-count-to', body);
        if (pre) el.setAttribute('data-prefix', hasPre ? pre : '');
        if (suf) el.setAttribute('data-suffix', hasSuf ? suf : '');
        el.removeAttribute('data-count-off');
      } else {
        el.setAttribute('data-count-off', '');
      }
      el.textContent = text;
      return;
    }
    if (SPLIT[u.type]) {
      if (val == null) {
        el.innerHTML = u.orig;
        if (u.aria) u.aria.setAttribute('aria-label', el.textContent);
        return;
      }
      var lines = sanitize(val).split('<br>').map(function (l) { return plainOf(l).replace(/\s+/g, ' ').trim(); });
      if (u.type === 'letters') {
        text = lines.join(' ').trim();
        var chars = Array.from ? Array.from(text) : text.split('');
        el.innerHTML = chars.map(function (c, j) { return spanTag(u.sp.cls, j, u.sp.idx, c === ' ' ? '&nbsp;' : esc(c)); }).join('');
        if (u.aria) u.aria.setAttribute('aria-label', text);
      } else if (u.type === 'words') {
        el.innerHTML = wordsHTML(lines.join(' '), u.sp, 0).html;
      } else {
        var out = [], at = 0;
        for (i = 0; i < lines.length; i++) {
          if (!lines[i]) continue;
          var r = wordsHTML(lines[i], u.sp.w, at);
          at += r.n;
          out.push(spanTag(u.sp.cls, 0, false, r.html));
        }
        el.innerHTML = out.join(' ');
      }
      return;
    }
    el.innerHTML = val == null ? u.orig : sanitize(val);
  }
  function setAttr(el, name, v) { if (v == null) el.removeAttribute(name); else el.setAttribute(name, v); }
  function effective(u) {
    return own(localEdits, u.key) ? localEdits[u.key] : own(fileEdits, u.key) ? fileEdits[u.key] : null;
  }
  /* Show a unit's current value; while editing, split text stays as one plain line. */
  function refreshUnit(u) {
    applyUnit(u, effective(u));
    if (editing && SPLIT[u.type]) u.el.innerHTML = flatOf(u);
    if (editing && u.type === 'count') u.el._done = true;
  }

  /* ---------- collect slides ------------------------------------------ */

  var incoming = Array.isArray(window.TAALLAM_SLIDES) ? window.TAALLAM_SLIDES : [];
  var byN = {}, maxN = TOTAL_MIN;
  incoming.forEach(function (s) {
    if (!s || !isFinite(s.n)) return;
    var n = Math.round(+s.n);
    if (n < 1) return;
    byN[n] = s;
    if (n > maxN) maxN = n;
  });
  var slides = [];
  for (var n = 1; n <= maxN; n++) {
    slides.push(byN[n] || {
      n: n, id: 'missing-' + n, theme: n % 2 ? 'black' : 'white', title: 'Slide ' + n, missing: true,
      html: '<p class="slide-missing">Slide ' + n + ' is not loaded.</p>'
    });
  }
  var N = slides.length;

  /* ---------- mount ---------------------------------------------------- */

  var SVGNS = 'http://www.w3.org/2000/svg';
  var LOGO_SRC = 'img/logo.png';
  var secs = [];

  function isHeroSlide(s) { return s.hero === true || (s.hero !== false && (s.n === 1 || s.n === 11)); }

  function cornerLogoHTML() {
    return '<div class="corner-logo" aria-hidden="true">' +
      '<span class="cl-glow"></span><span class="cl-disc"></span>' +
      '<svg class="cl-ring" viewBox="0 0 114 114"><circle cx="57" cy="57" r="55"></circle></svg>' +
      '<img src="' + LOGO_SRC + '" alt="">' +
      '</div>';
  }

  function enhanceHero(el) {
    if (el.querySelector('.lh-ring')) return;
    var bloom = doc.createElement('span'); bloom.className = 'lh-bloom';
    var pulse = doc.createElement('span'); pulse.className = 'lh-pulse';
    el.insertBefore(pulse, el.firstChild);
    el.insertBefore(bloom, el.firstChild);
    var holder = doc.createElement('div');
    holder.innerHTML =
      '<svg class="lh-ring" viewBox="0 0 180 180" aria-hidden="true"><circle cx="90" cy="90" r="58"></circle></svg>' +
      '<svg class="lh-orbit" viewBox="0 0 180 180" aria-hidden="true">' +
        '<circle class="lh-track" cx="90" cy="90" r="70"></circle>' +
        '<circle class="lh-dot" cx="160" cy="90" r="2.2"></circle>' +
        '<circle class="lh-dot s" cx="20" cy="90" r="1.3"></circle>' +
      '</svg>' +
      '<svg class="lh-orbit b" viewBox="0 0 180 180" aria-hidden="true">' +
        '<circle class="lh-dot" cx="90" cy="6" r="1.6"></circle>' +
        '<circle class="lh-dot s" cx="162.7" cy="132" r="1.1"></circle>' +
        '<circle class="lh-dot s" cx="17.3" cy="132" r="1.1"></circle>' +
      '</svg>';
    while (holder.firstChild) el.appendChild(holder.firstChild);
  }

  slides.forEach(function (s, i) {
    var sec = doc.createElement('section');
    var theme = s.theme === 'white' ? 'white' : 'black';
    s.theme = theme;
    sec.className = 'slide theme-' + theme;
    sec.setAttribute('data-id', s.id != null ? String(s.id) : 'slide-' + s.n);
    sec.setAttribute('data-n', String(s.n));
    var html = '';
    if (s.title) html += '<h1 class="slide-title">' + esc(s.title) + '</h1>';
    try {
      sec.innerHTML = html + (s.html || '');
    } catch (e) {
      sec.innerHTML = html;
    }
    /* find the editable text on the pristine markup and put saved edits in before anything animates */
    try {
      var sid = sec.getAttribute('data-id'), first = units.length, tops = [].slice.call(sec.children);
      for (var ti = 0; ti < tops.length; ti++) discover(sid, tops[ti], [ti]);
      for (var ui = first; ui < units.length; ui++) if (effective(units[ui]) != null) applyUnit(units[ui], effective(units[ui]));
    } catch (e) { if (window.console) console.warn('[deck] edits not applied:', e); }
    var heroes = sec.querySelectorAll('.logo-hero');
    for (var h = 0; h < heroes.length; h++) enhanceHero(heroes[h]);
    var wantLogo = s.logo !== false && s.logo !== 'none' && !heroes.length && s.n !== 1 && s.n !== 11;
    if (wantLogo) {
      var holder = doc.createElement('div');
      holder.innerHTML = cornerLogoHTML();
      var cl = holder.firstChild;
      if (s.logo === 'disc' || (theme === 'black' && s.logo !== 'plain')) cl.classList.add('on-disc');
      sec.appendChild(cl);
    }
    if (s.css) {
      var st = doc.createElement('style');
      st.setAttribute('data-slide-css', sec.getAttribute('data-id'));
      st.textContent = String(s.css);
      doc.head.appendChild(st);
    }
    stage.appendChild(sec);
    secs.push(sec);
  });

  /* chrome */
  var progress = doc.createElement('div');
  progress.id = 'progress';
  progress.innerHTML = '<i></i>';
  var counter = doc.createElement('div');
  counter.id = 'counter';
  stage.appendChild(progress);
  stage.appendChild(counter);

  var fsBtn = null, edBar = null, edHint = null, edResetAll = null;
  if (!STATIC) {
    fsBtn = doc.createElement('button');
    fsBtn.id = 'fs-btn';
    fsBtn.type = 'button';
    fsBtn.setAttribute('data-no-advance', '');
    fsBtn.setAttribute('aria-label', 'Fullscreen');
    fsBtn.innerHTML =
      '<svg class="fs-in" viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5"/></svg>' +
      '<svg class="fs-out" viewBox="0 0 24 24" aria-hidden="true"><path d="M9 4v5H4M20 9h-5V4M15 20v-5h5M4 15h5v5"/></svg>';
    stage.appendChild(fsBtn);

    edBar = doc.createElement('div');
    edBar.id = 'edbar';
    edBar.setAttribute('data-no-advance', '');
    edBar.innerHTML =
      '<span class="eb-label">Editing</span>' +
      '<button type="button" data-act="done">Done</button>' +
      '<button type="button" data-act="reset-slide">Reset slide</button>' +
      '<button type="button" data-act="reset-all">Reset all</button>' +
      '<button type="button" data-act="export">Export</button>' +
      '<span class="eb-hint" hidden>Put edits.js in the js folder to keep these edits on any laptop.</span>';
    doc.body.appendChild(edBar);
    edHint = edBar.querySelector('.eb-hint');
    edResetAll = edBar.querySelector('[data-act="reset-all"]');
  }

  /* preload */
  ['logo.png', 'teacher-register.png', 'cut-parent-home.png', 'cut-student-quran-homework.png', 'cut-parent-simple-update.png']
    .forEach(function (f) { var im = new Image(); im.src = 'img/' + f; });
  (function () {
    var imgs = stage.querySelectorAll('img');
    for (var i = 0; i < imgs.length; i++) {
      if (imgs[i].decode) { try { imgs[i].decode().catch(function () {}); } catch (e) { /* ignore */ } }
    }
  })();

  /* ---------- scaling -------------------------------------------------- */

  var scale = 1;
  function fit() {
    var vw = window.innerWidth || root.clientWidth || W, vh = window.innerHeight || root.clientHeight || H;
    scale = Math.max(0.05, Math.min(vw / W, vh / H));
    stage.style.transform = 'scale(' + scale + ')';
  }
  fit();

  function stageBox(el) {
    var sr = stage.getBoundingClientRect(), r = el.getBoundingClientRect();
    return {
      x: (r.left - sr.left) / scale, y: (r.top - sr.top) / scale,
      w: r.width / scale, h: r.height / scale
    };
  }

  /* White-theme slides with a dark panel under the corner logo get the white disc. */
  function detectDisc(i) {
    var s = slides[i], sec = secs[i];
    var cl = sec.querySelector('.corner-logo');
    if (!cl || s.logo === 'plain' || s.logo === 'disc' || s.theme === 'black') return;
    var px = 1466, py = 96, els = sec.querySelectorAll('*'), found = false;
    for (var j = 0; j < els.length && !found; j++) {
      var el = els[j];
      if (cl.contains(el) || el.classList.contains('ascii')) continue;
      var cs = getComputedStyle(el), m = /rgba?\(([^)]+)\)/.exec(cs.backgroundColor || '');
      if (!m) continue;
      var p = m[1].split(/[\s,\/]+/).map(parseFloat);
      var alpha = p.length > 3 && !isNaN(p[3]) ? p[3] : 1;
      if (alpha < 0.6 || (p[0] * 0.299 + p[1] * 0.587 + p[2] * 0.114) > 70) continue;
      var b = stageBox(el);
      if (b.w >= 110 && b.h >= 110 && px - 60 >= b.x && px + 60 <= b.x + b.w && py - 60 >= b.y - 30 && py + 60 <= b.y + b.h) found = true;
    }
    if (found) cl.classList.add('on-disc');
  }
  for (var di = 0; di < N; di++) { try { detectDisc(di); } catch (e) { /* ignore */ } }

  /* Centre (and disc radius) of the logo on a slide: wipes and ripples start here. */
  function originOf(i) {
    var sec = secs[i], el = sec.querySelector('.logo-hero'), b;
    if (el) { b = stageBox(el); return { x: b.x + b.w / 2, y: b.y + b.h / 2, r: b.w / 2, hero: true }; }
    el = sec.querySelector('.corner-logo');
    if (el) return { x: 1466, y: 96, r: el.classList.contains('on-disc') ? 48 : 0 };
    el = sec.querySelector('img[src*="logo"]');
    if (el) { b = stageBox(el); if (b.w > 0) return { x: b.x + b.w / 2, y: b.y + b.h / 2, r: 0, hero: true, rr: b.w * 0.66 }; }
    return { x: W / 2, y: H / 2, r: 0 };
  }

  /* ---------- ASCII field --------------------------------------------- */
  /* The field is drawn with single, isolated Arabic letters (the alphabet only).
     Safeguard: letters sit on a checkerboard, so no two letters are ever next to
     each other in any row or column. The cells between them hold a small dot.
     The background can therefore never spell a word or any text. Each cell's
     letter is fixed by a hash of its position; only its brightness animates. */

  var CW = 16, CH = 24, COLS = Math.ceil(W / CW), ROWS = Math.ceil(H / CH);
  var RAMP = ['.', '.', ':', ':', '-', '=', '+', '*'];
  var ORI = ['-', '\\', '|', '/'];
  var GLINT = ['*', '+', 'x', 'o', '0', '1', '<', '>', '[', ']', '(', ')', '#', '%'];
  var BLOOM = ['.', ':', '-', '=', '+', '*', '#', '%'];
  var AR = ['\u0627','\u0628','\u062A','\u062B','\u062C','\u062D','\u062E','\u062F','\u0630','\u0631','\u0632','\u0633','\u0634','\u0635','\u0636','\u0637','\u0638','\u0639','\u063A','\u0641','\u0642','\u0643','\u0644','\u0645','\u0646','\u0647','\u0648','\u064A'];
  var ARFONT = '"Geeza Pro", "Noto Naskh Arabic", "Noto Sans Arabic", "Segoe UI", Tahoma, Arial, ';
  var MONO = 'Menlo, Consolas, "DejaVu Sans Mono", "Courier New", monospace';
  var INK = '#111111', PAPER = '#FFFFFF', GOLD = '#E3A63B', RUST = '#96420A';
  var QPI = Math.PI / 4;

  function nz(x, y, t) {
    var w1 = Math.sin(x * 0.0021 + y * 0.0013 + t * 0.11);
    var w2 = Math.sin(-x * 0.0012 + y * 0.0024 - t * 0.09);
    var a = Math.sin((x * 0.8 + y * 0.6) * 0.0052 + 1.7 * w2 + t * 0.17);
    var b = Math.sin((-x * 0.5 + y * 0.86) * 0.0061 + 1.5 * w1 - t * 0.13);
    var c = Math.sin((x * 0.3 - y * 0.95) * 0.0037 + 1.2 * a + t * 0.07);
    return (a + b + c) * 0.3333;
  }
  function hash(i, s) {
    var v = Math.sin(i * 127.1 + s * 311.7) * 43758.5453;
    return v - Math.floor(v);
  }
  function smooth(a, b, v) {
    var t = clamp((v - a) / (b - a), 0, 1);
    return t * t * (3 - 2 * t);
  }

  function Field() {
    this.canvas = doc.createElement('canvas');
    this.canvas.className = 'ascii';
    this.canvas.setAttribute('aria-hidden', 'true');
    this.ctx = this.canvas.getContext('2d');
    this.sec = null;
    this.theme = 'black';
    this.hero = false;
    this.hx = W / 2; this.hy = H / 2; this.hr = 60;
    this.born = 0;
    this.ripple = null;
    this.k = 0;
    this.resize();
  }
  Field.prototype.resize = function () {
    var k = clamp(scale * (window.devicePixelRatio || 1), 1, 1.5);
    k = Math.round(k * 4) / 4;
    if (k === this.k) return;
    this.k = k;
    this.canvas.width = Math.round(W * k);
    this.canvas.height = Math.round(H * k);
  };
  Field.prototype.attach = function (i) {
    var sec = secs[i], s = slides[i];
    this.sec = sec;
    this.theme = s.theme;
    this.hero = isHeroSlide(s) && s.theme === 'black';
    var o = originOf(i);
    this.hx = o.x; this.hy = o.y; this.hr = o.r || o.rr || 60;
    this.born = nowMs() / 1000;
    this.ripple = null;
    sec.insertBefore(this.canvas, sec.firstChild);
  };
  Field.prototype.detach = function () {
    if (this.canvas.parentNode) this.canvas.parentNode.removeChild(this.canvas);
    this.sec = null;
    this.ripple = null;
  };
  Field.prototype.draw = function (t) {
    var c = this.ctx, k = this.k;
    if (!c) return;
    c.setTransform(k, 0, 0, k, 0, 0);
    c.clearRect(0, 0, W, H);
    c.font = '17px ' + ARFONT + MONO;
    c.textAlign = 'center';
    c.textBaseline = 'middle';

    var dark = this.theme === 'black';
    var base = dark ? PAPER : INK, acc = dark ? GOLD : RUST;
    var gBase = dark ? 1 : 0.58, gAcc = dark ? 1 : 0.66;
    var hero = this.hero, hx = this.hx, hy = this.hy, hr = this.hr;
    var age = STILL ? 99 : t - this.born;
    var grow = hero ? age * 760 : 0;
    var rp = this.ripple, rpR = -1, rpFade = 0;
    if (rp) {
      var ra = (t - rp.t0) / rp.dur;
      if (ra > 1.35 || ra < 0) { this.ripple = rp = null; }
      else {
        var e = wipeEase(Math.min(1, ra));
        rpR = rp.r0 + (rp.r1 - rp.r0) * (rp.reverse ? 1 - e : e);
        rpFade = ra < 1 ? 1 : 1 - (ra - 1) / 0.35;
      }
    }
    var S = 384, lastCol = null, row, col, x, y, i;
    var rot = STILL ? 0 : 0.1 * Math.sin(t * 0.07), rc = Math.cos(rot), rs = Math.sin(rot);

    for (row = 0; row < ROWS; row++) {
      y = row * CH + CH / 2;
      for (col = 0; col < COLS; col++) {
        x = col * CW + CW / 2;
        i = row * COLS + col;
        var a = 0, ch = '', accent = false;

        /* drifting haze */
        var nv = nz(x, y, t), v = 0.5 + 0.5 * nv;
        if (v > 0.5) {
          var hz = (v - 0.5) / 0.5;
          ch = RAMP[Math.min(RAMP.length - 1, (hz * RAMP.length) | 0)];
          a = 0.035 + 0.12 * hz;
        }

        /* contour lines of the same field, drawn with slanted strokes */
        var f = nv * 4 + 40, fr = f - Math.floor(f);
        if (fr < 0.075) {
          var gx = nz(x + 6, y, t) - nv, gy = nz(x, y + 6, t) - nv;
          var q = Math.round(Math.atan2(gx, -gy) / QPI);
          q = ((q % 4) + 4) % 4;
          ch = q === 0 && (i % 3 === 0) ? '~' : ORI[q];
          a = Math.max(a, 0.15);
        }

        /* eight-point star lattice that shimmers in and out */
        var sw = 0.5 + 0.5 * Math.sin(x * 0.0021 + y * 0.0017 - t * 0.31);
        sw = sw * sw * sw;
        if (sw > 0.08) {
          var u = ((x + 8) % S) / S - 0.5, w = ((y + 12) % S) / S - 0.5;
          var au = u < 0 ? -u : u, aw = w < 0 ? -w : w;
          var d1 = Math.max(au, aw) - 0.33, d2 = (au + aw) * 0.7071 - 0.33;
          var dm = d1 < d2 ? d1 : d2;
          if (dm > -0.03 && dm < 0.03) {
            var la = 0.2 * sw;
            if (la > a) {
              a = la;
              if (Math.abs(d1 - d2) < 0.035) ch = '+';
              else if (d1 < d2) ch = au > aw ? '|' : '-';
              else ch = (u * w > 0) ? '/' : '\\';
            }
          }
        }

        /* hero bloom: concentric eight-point stars opening out of the centre logo */
        if (hero) {
          var dx = x - hx, dy = y - hy, r = Math.sqrt(dx * dx + dy * dy);
          if (r > hr + 16 && r < grow + 80) {
            var px = dx * rc - dy * rs, py = dx * rs + dy * rc;
            var ax = px < 0 ? -px : px, ay = py < 0 ? -py : py;
            var m1 = ax > ay ? ax : ay, m2 = (ax + ay) * 0.7071;
            var sm = m1 < m2 ? m1 : m2;
            var rr = sm * 0.72 + r * 0.28;
            var wave = Math.sin(rr * 0.058 - t * 0.8);
            var fall = Math.exp(-r / 450) * smooth(hr + 16, hr + 60, r) * smooth(grow + 80, grow - 160, r);
            if (wave > 0.3) {
              var I = (wave - 0.3) / 0.7;
              var ba = 0.85 * I * fall + 0.02;
              if (ba > a) {
                a = ba;
                if (wave > 0.86) { ch = (i & 1) ? '*' : '+'; accent = true; }
                else if (m1 < m2) ch = ax > ay ? '|' : '-';
                else ch = (px * py > 0) ? '/' : '\\';
                if (I < 0.35) ch = I < 0.15 ? '.' : ':';
              }
            }
          }
        }

        /* ripple that follows the slide change */
        if (rp) {
          var rx = x - rp.x, ry = y - rp.y, rd = Math.sqrt(rx * rx + ry * ry) - rpR;
          if (rd < 0) rd = -rd * 2.2;
          if (rd < 150) {
            var re = 1 - rd / 150; re = re * re * rpFade;
            var rpa = 0.7 * re;
            if (rpa > a) {
              a = rpa;
              ch = re > 0.6 ? '0' : re > 0.32 ? 'o' : re > 0.12 ? ':' : '.';
              accent = true;
            }
          }
        }

        /* glints */
        var gp = t * 0.55 + hash(i, 0.5) * 7, gs = Math.floor(gp);
        if (hash(i, gs + 1) < (hero ? 0.0085 : 0.0055)) {
          var ge = Math.sin(Math.PI * (gp - gs)), ga = 0.72 * ge * ge;
          if (ga > a) {
            a = ga;
            ch = GLINT[(hash(i, gs + 7) * GLINT.length) | 0];
            accent = true;
          }
        }

        if (a < 0.014 || !ch) continue;
        if (((col + row) & 1) === 0) { ch = AR[(hash(i, 3.3) * AR.length) | 0]; a *= 1.45; }
        else { ch = '\u00B7'; a *= 0.5; }
        a *= accent ? gAcc : gBase;
        var colr = accent ? acc : base;
        if (colr !== lastCol) { c.fillStyle = colr; lastCol = colr; }
        c.globalAlpha = a > 1 ? 1 : a;
        c.fillText(ch, x, y);
      }
    }
    c.globalAlpha = 1;
  };

  var fields = [new Field(), new Field()];
  var STILL_T = 41.7;
  function freeField() { return fields[0].sec ? (fields[1].sec ? null : fields[1]) : fields[0]; }
  function fieldOf(sec) { return fields[0].sec === sec ? fields[0] : fields[1].sec === sec ? fields[1] : null; }

  /* ---------- counters ------------------------------------------------- */

  var counting = [], COUNT_SEL = '.count:not([data-count-off])';
  function countInfo(el) {
    if (el._tl) return el._tl;
    var raw = el.getAttribute('data-count-to') || '0';
    var to = parseFloat(raw.replace(/,/g, '')) || 0;
    var dec = (raw.split('.')[1] || '').replace(/\D/g, '').length;
    var pre = el.getAttribute('data-prefix') || '', suf = el.getAttribute('data-suffix') || '';
    var orig = el.textContent || '';
    var group = /,/.test(raw) || /\d,\d/.test(orig);
    function num(v) {
      var s = v.toFixed(dec);
      if (group) { var p = s.split('.'); p[0] = p[0].replace(/\B(?=(\d{3})+(?!\d))/g, ','); s = p.join('.'); }
      return s;
    }
    var fmt = function (v) { return pre + num(v) + suf; };
    var fin = fmt(to), ot = orig.trim();
    if (ot && ot.replace(/\D/g, '') === fin.replace(/\D/g, '')) {
      var hasPre = !pre || ot.indexOf(pre) === 0, hasSuf = !suf || ot.slice(-suf.length) === suf;
      fin = (hasPre && hasSuf) ? orig : pre + ot + suf;
    } else if (ot && !el.hasAttribute('data-count-to')) {
      fin = orig;
    }
    return (el._tl = { to: to, fmt: fmt, fin: fin });
  }
  function countsIn(el) {
    var out = [];
    if (el.classList && el.classList.contains('count') && !el.hasAttribute('data-count-off')) out.push(el);
    var q = el.querySelectorAll(COUNT_SEL);
    for (var i = 0; i < q.length; i++) out.push(q[i]);
    return out;
  }
  function startCount(el) {
    var info = countInfo(el);
    if (STILL || el._done) { el.textContent = info.fin; return; }
    if (el._run) return;
    el._run = true;
    el.textContent = info.fmt(0);
    counting.push({ el: el, t0: nowMs() + 120, dur: 1250, info: info });
    ensureLoop();
  }
  function finishCounts(sec) {
    for (var i = counting.length - 1; i >= 0; i--) {
      if (!sec || sec.contains(counting[i].el)) {
        counting[i].el.textContent = counting[i].info.fin;
        counting[i].el._run = false; counting[i].el._done = true;
        counting.splice(i, 1);
      }
    }
    if (sec) {
      var q = sec.querySelectorAll(COUNT_SEL);
      for (var j = 0; j < q.length; j++) { q[j].textContent = countInfo(q[j]).fin; q[j]._done = true; }
    }
  }
  function stepCounts(now) {
    for (var i = counting.length - 1; i >= 0; i--) {
      var c = counting[i], p = clamp((now - c.t0) / c.dur, 0, 1);
      if (p >= 1) {
        c.el.textContent = c.info.fin; c.el._run = false; c.el._done = true;
        counting.splice(i, 1);
      } else {
        var e = 1 - Math.pow(1 - p, 4), txt = c.info.fmt(c.info.to * e);
        if (c.el.textContent !== txt) c.el.textContent = txt;
      }
    }
  }
  function resetCounts(sec) {
    var q = sec.querySelectorAll(COUNT_SEL);
    for (var i = 0; i < q.length; i++) {
      var info = countInfo(q[i]);
      q[i]._run = false; q[i]._done = false;
      q[i].textContent = STILL ? info.fin : info.fmt(0);
    }
  }

  /* ---------- render loop --------------------------------------------- */

  var raf = 0, lastDraw = 0, fastUntil = 0;
  function tick(now) {
    raf = 0;
    if (counting.length) stepCounts(now);
    if (!STILL) {
      var interval = now < fastUntil ? 30 : 64;
      if (now - lastDraw >= interval) {
        lastDraw = now;
        var t = now / 1000;
        if (fields[0].sec) fields[0].draw(t);
        if (fields[1].sec) fields[1].draw(t);
      }
    }
    ensureLoop();
  }
  function ensureLoop() {
    if (raf || doc.hidden) return;
    if (STILL && !counting.length) return;
    raf = requestAnimationFrame(tick);
  }
  function drawStill() {
    for (var i = 0; i < 2; i++) if (fields[i].sec) fields[i].draw(STILL_T);
  }
  doc.addEventListener('visibilitychange', function () {
    if (doc.hidden) { if (raf) { cancelAnimationFrame(raf); raf = 0; } }
    else ensureLoop();
  });

  /* ---------- builds --------------------------------------------------- */

  var cur = -1, timers = [], pending = false, trans = null, doneFor = -1;

  function emit(name) {
    if (cur < 0) return;
    try {
      window.dispatchEvent(new CustomEvent(name, { detail: { n: slides[cur].n, id: secs[cur].getAttribute('data-id') } }));
    } catch (e) { /* ignore */ }
  }
  function buildsDone() {
    if (doneFor === cur || cur < 0) return;
    doneFor = cur;
    emit('taallam:builds-done');
  }

  function clearTimers() {
    for (var i = 0; i < timers.length; i++) clearTimeout(timers[i]);
    timers = [];
    pending = false;
  }
  function later(fn, ms) { var id = setTimeout(fn, ms); timers.push(id); return id; }

  function resetBuilds(sec) {
    var els = sec.querySelectorAll('[data-build]');
    sec.classList.add('no-anim');
    for (var i = 0; i < els.length; i++) els[i].classList.remove('in');
    resetCounts(sec);
    void sec.offsetWidth;
    sec.classList.remove('no-anim');
  }
  function reveal(el) {
    el.classList.add('in');
    var cs = countsIn(el);
    for (var i = 0; i < cs.length; i++) startCount(cs[i]);
  }
  function revealAll(sec, instant) {
    var els = sec.querySelectorAll('[data-build]');
    if (instant) sec.classList.add('no-anim');
    for (var i = 0; i < els.length; i++) els[i].classList.add('in');
    finishCounts(sec);
    if (instant) { void sec.offsetWidth; sec.classList.remove('no-anim'); }
  }
  function scheduleBuilds(sec, delay) {
    var els = sec.querySelectorAll('[data-build]'), groups = {}, keys = [], i;
    for (i = 0; i < els.length; i++) {
      var k = parseFloat(els[i].getAttribute('data-build'));
      if (!isFinite(k)) k = 1;
      if (!groups[k]) { groups[k] = []; keys.push(k); }
      groups[k].push(els[i]);
    }
    keys.sort(function (a, b) { return a - b; });
    var step = clamp(2600 / Math.max(1, keys.length), 190, 340);
    pending = true;
    /* counters that are not inside any build start with the slide */
    later(function () {
      var cs = sec.querySelectorAll(COUNT_SEL);
      for (var j = 0; j < cs.length; j++) if (!cs[j].closest('[data-build]')) startCount(cs[j]);
    }, delay);
    keys.forEach(function (k, idx) {
      later(function () { groups[k].forEach(reveal); }, delay + idx * step);
    });
    later(function () { pending = false; buildsDone(); }, delay + Math.max(0, keys.length - 1) * step + 450);
  }
  function completeBuilds() {
    clearTimers();
    finishTransition();
    if (cur >= 0) { revealAll(secs[cur], false); buildsDone(); }
  }

  /* ---------- transitions ---------------------------------------------- */

  function farCorner(o) {
    var dx = Math.max(o.x, W - o.x), dy = Math.max(o.y, H - o.y);
    return Math.sqrt(dx * dx + dy * dy) + 24;
  }
  function circle(r, o) { return 'circle(' + r.toFixed(1) + 'px at ' + o.x.toFixed(1) + 'px ' + o.y.toFixed(1) + 'px)'; }

  function contentOut(sec, dir, ms) {
    var kids = sec.children, list = [];
    for (var i = 0; i < kids.length; i++) {
      var kid = kids[i];
      if (kid.classList.contains('ascii')) continue;
      try {
        list.push(kid.animate(
          [{ opacity: 0, translate: (-64 * dir) + 'px 0' }],
          { duration: ms, easing: 'cubic-bezier(.5,0,.85,.45)', fill: 'forwards' }
        ));
      } catch (e) { /* ignore */ }
    }
    return list;
  }

  /* a thin gold line that rides the edge of the wipe */
  var wipeRing = doc.createElement('div');
  wipeRing.className = 'wipe-ring';
  stage.appendChild(wipeRing);
  function ringAnim(o, r0, r1, rmax) {
    var d = rmax * 2;
    wipeRing.style.width = wipeRing.style.height = d + 'px';
    wipeRing.style.left = (o.x - rmax) + 'px';
    wipeRing.style.top = (o.y - rmax) + 'px';
    wipeRing.style.display = 'block';
    var s0 = Math.max(0.001, r0 / rmax), s1 = Math.max(0.001, r1 / rmax);
    return wipeRing.animate(
      [{ transform: 'scale(' + s0 + ')', opacity: 0 }, { opacity: 1, offset: 0.12 }, { opacity: 1, offset: 0.8 }, { transform: 'scale(' + s1 + ')', opacity: 0 }],
      { duration: WIPE_MS, easing: WIPE_EASE, fill: 'forwards' });
  }

  function endTransition() {
    var tr = trans;
    if (!tr) return;
    trans = null;
    var a = tr.a, fa = fieldOf(a);
    a.classList.remove('active', 'leaving', 'on-top', 'wiping');
    tr.b.classList.remove('wiping');
    if (fa) fa.detach();
    wipeRing.style.display = 'none';
    for (var i = 0; i < tr.anims.length; i++) { try { tr.anims[i].cancel(); } catch (e) { /* ignore */ } }
  }
  function finishTransition() {
    if (!trans) return;
    endTransition();
  }

  function ripple(o, r0, r1, reverse, durMs) {
    var t0 = nowMs() / 1000;
    for (var i = 0; i < 2; i++) {
      if (fields[i].sec) fields[i].ripple = { x: o.x, y: o.y, r0: r0, r1: r1, reverse: !!reverse, t0: t0, dur: durMs / 1000 };
    }
    fastUntil = nowMs() + durMs * 1.4 + 200;
  }

  /* Jump finite animations to their end; while editing, hold the endless ones still. */
  var heldAnims = [];
  function settleAnims(sec) {
    if (!sec || !sec.getAnimations) return;
    var list, i;
    try { list = sec.getAnimations({ subtree: true }); } catch (e) { return; }
    for (i = 0; i < list.length; i++) {
      try {
        var tm = list[i].effect && list[i].effect.getComputedTiming ? list[i].effect.getComputedTiming() : null;
        if (tm && tm.endTime === Infinity) { if (editing) { list[i].pause(); heldAnims.push(list[i]); } }
        else list[i].finish();
      } catch (e2) { /* ignore */ }
    }
  }
  function releaseAnims() {
    for (var i = 0; i < heldAnims.length; i++) {
      try { if (heldAnims[i].playState === 'paused') heldAnims[i].play(); } catch (e) { /* ignore */ }
    }
    heldAnims = [];
  }

  function show(to, opts) {
    opts = opts || {};
    var was = cur;
    showRaw(to, opts);
    if (cur === was) return;
    if (editing || opts.instant) { completeBuilds(); settleAnims(secs[cur]); }
    if (!pending) buildsDone();
  }

  function showRaw(to, opts) {
    to = clamp(to, 0, N - 1);
    if (to === cur) return;
    finishTransition();
    clearTimers();

    var from = cur, dir = to > from ? 1 : -1;
    var a = from >= 0 ? secs[from] : null, b = secs[to];
    if (a) {
      finishCounts(a);
      safeCall(slides[from].onLeave, slides[from], a);
    }
    cur = to;
    doneFor = -1;

    resetBuilds(b);
    var fb = freeField();
    if (!fb) { fields[1].detach(); fb = fields[1]; }
    fb.resize();
    fb.attach(to);
    b.classList.remove('leaving', 'on-top');
    b.classList.add('active');
    void b.offsetWidth;
    safeCall(slides[to].onEnter, slides[to], b);
    updateChrome();
    emit('taallam:slidechange');

    if (STILL || !CAN_ANIMATE || opts.instant) {
      if (a) { a.classList.remove('active', 'leaving', 'on-top'); var fa0 = fieldOf(a); if (fa0) fa0.detach(); }
      revealAll(b, true);
      if (STILL) drawStill(); else ensureLoop();
      return;
    }

    var back = !!a && dir < 0;
    if (!a) {
      /* first paint: rise out of the dark */
      try { b.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 700, easing: 'ease-out' }); } catch (e) { /* ignore */ }
      var o0 = originOf(to);
      ripple(o0, o0.r, farCorner(o0), false, 1500);
      scheduleBuilds(b, 520);
      ensureLoop();
      return;
    }

    a.classList.add('leaving');
    var anims = [], main, o, rmax;
    var differ = slides[from].theme !== slides[to].theme;

    if (differ && !back) {
      /* the new theme opens out of the old slide's logo */
      o = originOf(from); rmax = farCorner(o);
      var r0 = slides[to].theme === 'white' ? o.r : 0;
      b.classList.add('wiping');
      main = b.animate([{ clipPath: circle(r0, o) }, { clipPath: circle(rmax, o) }],
        { duration: WIPE_MS, easing: WIPE_EASE, fill: 'forwards' });
      anims = contentOut(a, 1, 460);
      anims.push(ringAnim(o, r0, rmax, rmax));
      ripple(o, r0, rmax, false, WIPE_MS);
      scheduleBuilds(b, 560);
    } else if (differ) {
      /* going back: the slide we leave closes into the logo of the one before */
      o = originOf(to); rmax = farCorner(o);
      var r1 = slides[from].theme === 'white' ? o.r : 0;
      a.classList.add('on-top', 'wiping');
      revealAll(b, true);
      main = a.animate([{ clipPath: circle(rmax, o) }, { clipPath: circle(r1, o) }],
        { duration: WIPE_MS, easing: WIPE_EASE, fill: 'forwards' });
      anims.push(ringAnim(o, rmax, r1, rmax));
      ripple(o, r1, rmax, true, WIPE_MS);
    } else {
      /* same theme (jumps): the content drifts out and the next one settles in */
      o = originOf(to);
      main = b.animate([{ opacity: 0 }, { opacity: 1 }], { duration: FADE_MS, easing: 'cubic-bezier(.4,0,.2,1)', fill: 'forwards' });
      anims = contentOut(a, dir, 420);
      ripple(o, o.r, farCorner(o), false, 1200);
      if (back) revealAll(b, false); else scheduleBuilds(b, 420);
    }
    anims.push(main);
    trans = { a: a, b: b, anims: anims };
    var mine = trans;
    main.onfinish = function () { if (trans === mine) endTransition(); };
    ensureLoop();
  }

  /* ---------- chrome, navigation -------------------------------------- */

  var hashStatic = /static/.test(String(location.hash));
  var hashMotion = /motion/.test(String(location.hash));
  var countTimer = 0, chromeTimer = 0, digits = '', digitTimer = 0, cursorWanted = false;

  function updateChrome() {
    progress.firstChild.style.transform = 'scaleX(' + (N > 1 ? cur / (N - 1) : 1) + ')';
    counter.textContent = (cur + 1) + ' / ' + N;
    flashCount(1600);
    var h = '#' + (cur + 1) + (hashStatic ? '?static' : hashMotion ? '?motion' : '');
    if (location.hash !== h) {
      try { history.replaceState(null, '', h); } catch (e) { try { location.hash = h; } catch (e2) { /* ignore */ } }
    }
  }
  function flashCount(ms) {
    root.classList.add('show-count');
    clearTimeout(countTimer);
    countTimer = setTimeout(function () { root.classList.remove('show-count'); }, ms);
  }
  /* The cursor is hidden for the whole talk; C brings it (and the hover controls) back. */
  function cursorOn() { return cursorWanted || editing; }
  function syncCursor() {
    root.classList.toggle('cursor-on', cursorOn());
    if (cursorOn()) flashChrome(2400);
    else { clearTimeout(chromeTimer); root.classList.remove('show-chrome'); }
  }
  function flashChrome(ms) {
    if (STATIC) return;
    root.classList.add('show-chrome');
    clearTimeout(chromeTimer);
    chromeTimer = setTimeout(function () { root.classList.remove('show-chrome'); }, ms);
  }

  function next() {
    if (trans || pending) { completeBuilds(); return; }
    if (cur < N - 1) show(cur + 1);
  }
  function prev() {
    if (cur > 0) show(cur - 1);
  }
  function goTo(n) { show(clamp((n | 0) - 1, 0, N - 1)); }

  function isFullscreen() { return !!(doc.fullscreenElement || doc.webkitFullscreenElement); }
  function toggleFullscreen() {
    try {
      if (isFullscreen()) {
        var out = doc.exitFullscreen || doc.webkitExitFullscreen;
        if (out) { var q = out.call(doc); if (q && q.catch) q.catch(function () {}); }
      } else {
        var req = root.requestFullscreen || root.webkitRequestFullscreen;
        if (req) { var p = req.call(root); if (p && p.catch) p.catch(function () {}); }
      }
    } catch (e) { /* ignore */ }
  }
  function onFullscreenChange() {
    root.classList.toggle('is-fs', isFullscreen());
    fit();
  }
  doc.addEventListener('fullscreenchange', onFullscreenChange);
  doc.addEventListener('webkitfullscreenchange', onFullscreenChange);
  if (fsBtn) {
    fsBtn.addEventListener('mousedown', function (ev) { ev.preventDefault(); });
    fsBtn.addEventListener('click', function () { fsBtn.blur(); toggleFullscreen(); });
  }

  /* ---------- edit mode ------------------------------------------------ */

  var armTimer = 0;
  function blurActive() {
    var a = doc.activeElement;
    if (a && a !== doc.body && a.blur) a.blur();
  }
  function refit() {
    if (cur >= 0) safeCall(slides[cur].onEnter, slides[cur], secs[cur]);
  }
  function canonOf(u) {
    if (u.type === 'count') return esc((u.el.textContent || '').trim());
    var h = trimBr(sanitize(u.el.innerHTML));
    if (u.type === 'letters' || u.type === 'words') h = h.replace(/<br>/g, ' ');
    return h;
  }
  function setEditable(el, on) {
    if (on) {
      try { el.contentEditable = 'plaintext-only'; } catch (e) { el.contentEditable = 'true'; }
      if (el.contentEditable !== 'plaintext-only') el.contentEditable = 'true';
      el.setAttribute('data-ed', '');
      el.spellcheck = false;
    } else {
      el.removeAttribute('contenteditable');
      el.removeAttribute('data-ed');
      el.removeAttribute('spellcheck');
    }
  }
  /* every keystroke is saved; the markup is tidied when the field is left */
  function storeUnit(u) {
    var now = canonOf(u);
    var baseVal = own(fileEdits, u.key) ? fileEdits[u.key] : u.base;
    if (now === baseVal) delete localEdits[u.key]; else localEdits[u.key] = now;
    u.dirty = true;
    saveLocal();
  }
  function commitUnit(u) {
    if (!u.dirty) return;
    u.dirty = false;
    refreshUnit(u);
    if (u.sid === secs[cur].getAttribute('data-id')) { refit(); settleAnims(secs[cur]); }
  }
  function disarmReset() {
    clearTimeout(armTimer);
    if (edResetAll) edResetAll.classList.remove('armed');
  }
  function resetEdits(sid) {
    var k, i;
    for (k in localEdits) if (own(localEdits, k) && (sid == null || k.indexOf(sid + '::') === 0)) delete localEdits[k];
    saveLocal();
    for (i = 0; i < units.length; i++) if (sid == null || units[i].sid === sid) { units[i].dirty = false; refreshUnit(units[i]); }
    refit();
    settleAnims(secs[cur]);
  }
  function editsText() {
    return 'window.TAALLAM_EDITS = ' + JSON.stringify(mergedEdits(), null, 2) + ';\n';
  }
  function exportEdits() {
    try {
      var url = URL.createObjectURL(new Blob([editsText()], { type: 'text/javascript' }));
      var a = doc.createElement('a');
      a.href = url;
      a.download = 'edits.js';
      a.style.display = 'none';
      a.setAttribute('data-no-advance', '');
      doc.body.appendChild(a);
      a.click();
      setTimeout(function () { if (a.parentNode) a.parentNode.removeChild(a); URL.revokeObjectURL(url); }, 1500);
    } catch (e) { if (window.console) console.warn('[deck] export failed:', e); }
    if (edHint) edHint.hidden = false;
  }
  function setEditing(on) {
    on = !!on;
    if (STATIC || on === editing) return;
    var i, u;
    if (on) {
      completeBuilds();
      editing = T.editing = true;
      root.classList.add('editing');
      for (i = 0; i < units.length; i++) {
        u = units[i];
        if (SPLIT[u.type]) u.el.innerHTML = flatOf(u);
        setEditable(u.el, true);
      }
      if (edHint) edHint.hidden = true;
      disarmReset();
      syncCursor();
      settleAnims(secs[cur]);
      refit();
    } else {
      blurActive();
      for (i = 0; i < units.length; i++) commitUnit(units[i]);
      editing = T.editing = false;
      root.classList.remove('editing');
      for (i = 0; i < units.length; i++) {
        u = units[i];
        setEditable(u.el, false);
        if (SPLIT[u.type]) applyUnit(u, effective(u));
      }
      disarmReset();
      syncCursor();
      releaseAnims();
      settleAnims(secs[cur]);
      refit();
    }
  }
  function unitOf(t) {
    while (t && t !== stage) { if (t._edU) return t._edU; t = t.parentNode; }
    return null;
  }
  stage.addEventListener('input', function (ev) {
    var u = editing && unitOf(ev.target);
    if (u) storeUnit(u);
  });
  stage.addEventListener('focusout', function (ev) {
    var u = editing && unitOf(ev.target);
    if (u) commitUnit(u);
  });
  stage.addEventListener('paste', function (ev) {
    if (!editing || !unitOf(ev.target)) return;
    var text = '';
    try { text = (ev.clipboardData || window.clipboardData).getData('text') || ''; } catch (e) { /* ignore */ }
    ev.preventDefault();
    try { doc.execCommand('insertText', false, text.replace(/[\r\n]+/g, ' ')); } catch (e2) { /* ignore */ }
  });
  stage.addEventListener('drop', function (ev) { if (editing) ev.preventDefault(); });
  if (edBar) {
    edBar.addEventListener('mousedown', function (ev) { ev.preventDefault(); });
    edBar.addEventListener('click', function (ev) {
      var b = ev.target && ev.target.closest ? ev.target.closest('button[data-act]') : null;
      if (!b) return;
      var act = b.getAttribute('data-act');
      blurActive();
      if (act !== 'reset-all') disarmReset();
      if (act === 'done') setEditing(false);
      else if (act === 'reset-slide') resetEdits(secs[cur].getAttribute('data-id'));
      else if (act === 'export') exportEdits();
      else if (act === 'reset-all') {
        /* one confirming click on the button itself */
        if (b.classList.contains('armed')) { disarmReset(); resetEdits(null); }
        else { b.classList.add('armed'); clearTimeout(armTimer); armTimer = setTimeout(disarmReset, 3000); }
      }
    });
  }

  doc.addEventListener('keydown', function (ev) {
    var tg = ev.target;
    if (tg && tg.isContentEditable) {
      /* typing: the deck keys are off; Enter and Esc finish the field */
      if (ev.isComposing) return;
      if (ev.key === 'Enter') { ev.preventDefault(); tg.blur(); }
      else if (ev.key === 'Escape') { ev.preventDefault(); tg.blur(); }
      return;
    }
    if (ev.metaKey || ev.ctrlKey || ev.altKey) return;
    var k = ev.key;
    if (k === 'Escape') { if (editing) { ev.preventDefault(); setEditing(false); } return; }
    if ((k === 'e' || k === 'E') && !STATIC) { ev.preventDefault(); setEditing(!editing); return; }
    if ((k === 'c' || k === 'C') && !STATIC) { cursorWanted = !cursorWanted; syncCursor(); return; }
    if ((k === ' ' || k === 'Spacebar' || k === 'Enter') && !digits && tg && tg.closest && tg.closest('button, a, [data-no-advance]')) return;
    if (/^[0-9]$/.test(k)) {
      digits = (digits + k).slice(-2);
      counter.textContent = digits + ' / ' + N;
      flashCount(2200);
      clearTimeout(digitTimer);
      digitTimer = setTimeout(function () { digits = ''; counter.textContent = (cur + 1) + ' / ' + N; }, 2200);
      return;
    }
    if (k === 'Enter' && digits) {
      var target = parseInt(digits, 10);
      digits = ''; clearTimeout(digitTimer);
      counter.textContent = (cur + 1) + ' / ' + N;
      if (target >= 1) goTo(target);
      ev.preventDefault();
      return;
    }
    switch (k) {
      case 'ArrowRight': case 'ArrowDown': case 'PageDown': case ' ': case 'Spacebar': case 'Enter':
        ev.preventDefault(); next(); break;
      case 'ArrowLeft': case 'ArrowUp': case 'PageUp': case 'Backspace':
        ev.preventDefault(); prev(); break;
      case 'Home': ev.preventDefault(); show(0); break;
      case 'End': ev.preventDefault(); show(N - 1); break;
      case 'f': case 'F': toggleFullscreen(); break;
      default: break;
    }
  });

  var suppressClickUntil = 0, clickSnap = null, clickSnapT = 0;
  var NO_ADVANCE = 'a, button, input, textarea, select, [data-no-advance]';
  doc.addEventListener('click', function (ev) {
    if (ev.button) return;
    if (editing) return;
    if (nowMs() < suppressClickUntil) return;
    var t = ev.target;
    if (t && t.closest && t.closest(NO_ADVANCE)) return;
    /* remember where a possible double-click started, so it can be undone */
    if (nowMs() - clickSnapT > 600) { clickSnap = cur; clickSnapT = nowMs(); }
    next();
  });
  /* double-click on the stage: fullscreen. The two clicks' "next" is taken back. */
  doc.addEventListener('dblclick', function (ev) {
    if (editing) return;
    var t = ev.target;
    if (t && t.closest && t.closest(NO_ADVANCE)) return;
    if (clickSnap != null && nowMs() - clickSnapT < 1500 && clickSnap !== cur) show(clickSnap, { instant: true });
    clickSnap = null; clickSnapT = 0;
    toggleFullscreen();
  });

  var touch = null;
  doc.addEventListener('touchstart', function (ev) {
    if (ev.touches.length !== 1) { touch = null; return; }
    touch = { x: ev.touches[0].clientX, y: ev.touches[0].clientY };
  }, { passive: true });
  doc.addEventListener('touchend', function (ev) {
    if (!touch || !ev.changedTouches.length) return;
    var dx = ev.changedTouches[0].clientX - touch.x, dy = ev.changedTouches[0].clientY - touch.y;
    touch = null;
    if (Math.abs(dx) > 48 && Math.abs(dx) > Math.abs(dy) * 1.3) {
      suppressClickUntil = nowMs() + 500;
      if (dx < 0) next(); else prev();
    }
  }, { passive: true });

  var lastMouse = '';
  doc.addEventListener('mousemove', function (ev) {
    var key = ev.screenX + ',' + ev.screenY;
    if (key === lastMouse) return;
    lastMouse = key;
    if (!cursorOn()) return;
    flashChrome(2400);
    flashCount(2400);
  });

  function hashIndex() {
    var m = /(\d+)/.exec(String(location.hash));
    return m ? clamp(parseInt(m[1], 10) - 1, 0, N - 1) : 0;
  }
  window.addEventListener('hashchange', function () {
    var i = hashIndex();
    if (i !== cur) show(i);
  });

  var resizeTimer = 0;
  window.addEventListener('resize', function () {
    fit();
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(function () {
      fields[0].resize(); fields[1].resize();
      if (STILL) drawStill(); else lastDraw = 0;
    }, 150);
  });

  /* ---------- public API and start ------------------------------------ */

  T.next = next;
  T.prev = prev;
  T.go = goTo;
  T.current = function () { return cur + 1; };
  T.count = N;
  T.editing = false;
  T.edit = setEditing;
  T.editsText = editsText;
  T.fullscreen = toggleFullscreen;

  show(hashIndex());
})();
