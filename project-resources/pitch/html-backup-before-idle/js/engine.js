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
  /* Symbols only, from the contract's set. Never letters. */

  var CW = 16, CH = 24, COLS = Math.ceil(W / CW), ROWS = Math.ceil(H / CH);
  var RAMP = ['.', '.', ':', ':', '-', '=', '+', '*'];
  var ORI = ['-', '\\', '|', '/'];
  var GLINT = ['*', '+', 'x', 'o', '0', '1', '<', '>', '[', ']', '(', ')', '#', '%'];
  var BLOOM = ['.', ':', '-', '=', '+', '*', '#', '%'];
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
    c.font = '600 15px ' + MONO;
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

  var counting = [];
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
    if (el.classList && el.classList.contains('count')) out.push(el);
    var q = el.querySelectorAll('.count');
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
      var q = sec.querySelectorAll('.count');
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
    var q = sec.querySelectorAll('.count');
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

  var cur = -1, timers = [], pending = false, trans = null;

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
      var cs = sec.querySelectorAll('.count');
      for (var j = 0; j < cs.length; j++) if (!cs[j].closest('[data-build]')) startCount(cs[j]);
    }, delay);
    keys.forEach(function (k, idx) {
      later(function () { groups[k].forEach(reveal); }, delay + idx * step);
    });
    later(function () { pending = false; }, delay + Math.max(0, keys.length - 1) * step + 450);
  }
  function completeBuilds() {
    clearTimers();
    finishTransition();
    if (cur >= 0) revealAll(secs[cur], false);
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

  function show(to, opts) {
    opts = opts || {};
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

    if (STILL || !CAN_ANIMATE) {
      if (a) { a.classList.remove('active', 'leaving', 'on-top'); var fa0 = fieldOf(a); if (fa0) fa0.detach(); }
      revealAll(b, true);
      drawStill();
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
  var countTimer = 0, cursorTimer = 0, digits = '', digitTimer = 0;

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
  function wakeCursor() {
    root.classList.remove('cursor-idle');
    clearTimeout(cursorTimer);
    cursorTimer = setTimeout(function () { root.classList.add('cursor-idle'); }, 2400);
  }

  function next() {
    if (trans || pending) { completeBuilds(); return; }
    if (cur < N - 1) show(cur + 1);
  }
  function prev() {
    if (cur > 0) show(cur - 1);
  }
  function goTo(n) { show(clamp((n | 0) - 1, 0, N - 1)); }

  function toggleFullscreen() {
    try {
      if (doc.fullscreenElement || doc.webkitFullscreenElement) {
        (doc.exitFullscreen || doc.webkitExitFullscreen).call(doc);
      } else {
        var req = root.requestFullscreen || root.webkitRequestFullscreen;
        if (req) { var p = req.call(root); if (p && p.catch) p.catch(function () {}); }
      }
    } catch (e) { /* ignore */ }
  }

  doc.addEventListener('keydown', function (ev) {
    if (ev.metaKey || ev.ctrlKey || ev.altKey) return;
    var k = ev.key;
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

  var suppressClickUntil = 0;
  doc.addEventListener('click', function (ev) {
    if (ev.button) return;
    if (nowMs() < suppressClickUntil) return;
    var t = ev.target;
    if (t && t.closest && t.closest('a, button, input, textarea, select, [data-no-advance]')) return;
    next();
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
    wakeCursor();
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

  if (!STATIC) cursorTimer = setTimeout(function () { root.classList.add('cursor-idle'); }, 2400);
  show(hashIndex());
})();
