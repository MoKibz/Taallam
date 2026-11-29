/* Ta'allam deck: idle icon animations.

   When the active slide has finished its builds and then sat for about four
   seconds, its icons play small looping "character" animations, one at a
   time. Everything stops and resets the instant the slide changes.

   Loads after js/engine.js. Needs nothing from the engine beyond the DOM it
   already builds (.slide.active, [data-build].in, .ico). All motion uses the
   Web Animations API, so the slides' own CSS animations are left alone and a
   cancelled animation puts the icon back exactly as it was.

   Debug: window.TAALLAM_IDLE = { play(name, at), start(), stop(), names() } */
(function () {
  'use strict';

  var doc = document, root = doc.documentElement;
  var T = window.TAALLAM = window.TAALLAM || {};
  var NS = 'http://www.w3.org/2000/svg';
  var EASE = 'cubic-bezier(.2,.8,.2,1)';
  var INOUT = 'cubic-bezier(.45,0,.25,1)';
  var START_AFTER = 4000;   /* ms of stillness after the last build */
  var POLL = 250;

  var noop = function () { return false; };
  var api = window.TAALLAM_IDLE = { play: noop, start: noop, stop: noop, names: function () { return []; } };

  /* ---------- do nothing in still modes -------------------------------- */

  var query = String(location.search) + String(location.hash);
  var forceMotion = /[?&#]motion\b/.test(query);
  var reduced = !forceMotion && !!(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches);
  if (/[?&#]static\b/.test(query) || T.static || T.still || reduced ||
      root.classList.contains('static') || root.classList.contains('still')) return;
  if (typeof Element === 'undefined' || !Element.prototype.animate) return;

  var stage = doc.getElementById('stage');
  if (!stage) return;

  /* ---------- small helpers -------------------------------------------- */

  function cssVar(name, el) {
    try { return getComputedStyle(el || root).getPropertyValue(name).trim(); } catch (e) { return ''; }
  }
  function accentOf(el) {
    var a = cssVar('--accent', el);
    if (a) return a;
    var dark = el && el.closest && el.closest('.theme-black, .on-black');
    return cssVar(dark ? '--gold' : '--rust') || 'currentColor';
  }
  function strokeOf(el) {
    try { return getComputedStyle(el).stroke || 'currentColor'; } catch (e) { return 'currentColor'; }
  }
  function lengthOf(el) {
    try { return el.getTotalLength(); } catch (e) { return 0; }
  }
  /* transforms about a point, in the icon's own 24 x 24 units */
  function rot(a, x, y) { return 'translate(' + x + 'px,' + y + 'px) rotate(' + a + 'deg) translate(' + (-x) + 'px,' + (-y) + 'px)'; }
  function scl(s, x, y) { return 'translate(' + x + 'px,' + y + 'px) scale(' + s + ') translate(' + (-x) + 'px,' + (-y) + 'px)'; }
  function mov(x, y) { return 'translate(' + x + 'px,' + y + 'px)'; }
  /* A stroke that is partly hidden. hidden = 0 is the whole stroke.
     fromEnd keeps the visible part attached to the end of the path. */
  function dash(L, hidden, fromEnd) {
    return { strokeDasharray: L + ' 100', strokeDashoffset: fromEnd ? L + 100 - hidden : hidden };
  }
  function mix(a, b) { var k; for (k in b) if (Object.prototype.hasOwnProperty.call(b, k)) a[k] = b[k]; return a; }

  /* ---------- effects in flight (one actor at a time) ------------------ */

  var fxAnims = [], fxNodes = [];

  function clearFx() {
    var i;
    for (i = 0; i < fxAnims.length; i++) { try { fxAnims[i].cancel(); } catch (e) { /* ignore */ } }
    for (i = 0; i < fxNodes.length; i++) { if (fxNodes[i].parentNode) fxNodes[i].parentNode.removeChild(fxNodes[i]); }
    fxAnims = [];
    fxNodes = [];
  }

  /* The toolbox handed to each animation. */
  function Ctx(el) {
    this.el = el;
    this.accent = accentOf(el);
    this.gold = cssVar('--gold') || this.accent;
    this.paper = cssVar('--paper');
  }
  /* frames: keyframes with offsets. Each frame without its own easing gets opts.ease. */
  Ctx.prototype.anim = function (el, frames, dur, opts) {
    if (!el || !el.animate) return null;
    opts = opts || {};
    var ease = opts.ease || 'ease-in-out', i, o;
    for (i = 0; i < frames.length; i++) if (!frames[i].easing) frames[i].easing = ease;
    o = { duration: dur, delay: opts.delay || 0, fill: 'none', easing: 'linear' };
    if (opts.pseudo) o.pseudoElement = opts.pseudo;
    try {
      var a = el.animate(frames, o);
      fxAnims.push(a);
      return a;
    } catch (e) { return null; }
  };
  /* An overlay shape inside the icon's svg. under = behind the icon's strokes. */
  Ctx.prototype.shape = function (svg, tag, attrs, under) {
    var n = doc.createElementNS(NS, tag), k;
    for (k in attrs) if (Object.prototype.hasOwnProperty.call(attrs, k)) n.setAttribute(k, attrs[k]);
    n.setAttribute('class', 'idle-fx');
    n.setAttribute('opacity', '0');
    if (under && svg.firstChild) svg.insertBefore(n, svg.firstChild); else svg.appendChild(n);
    fxNodes.push(n);
    return n;
  };
  /* An overlay element inside an html box (which must already be positioned). */
  Ctx.prototype.box = function (parent, cls) {
    var n = doc.createElement('span');
    n.className = 'idle-fx ' + cls;
    n.setAttribute('aria-hidden', 'true');
    parent.appendChild(n);
    fxNodes.push(n);
    return n;
  };
  Ctx.prototype.stroke = strokeOf;

  /* Erase a stroke, draw it again in the accent, then let the colour settle. */
  function redraw(c, el, dur) {
    var L = lengthOf(el), rest = strokeOf(el), a = c.accent;
    if (!L) return;
    c.anim(el, [
      mix({ offset: 0, stroke: rest }, dash(L, 0)),
      mix({ offset: .16, stroke: a }, dash(L, L + 1)),
      mix({ offset: .27, stroke: a, easing: EASE }, dash(L, L + 1)),
      mix({ offset: .64, stroke: a }, dash(L, 0)),
      mix({ offset: .82, stroke: a }, dash(L, 0)),
      mix({ offset: 1, stroke: rest }, dash(L, 0))
    ], dur);
  }

  /* ---------- the icon animations --------------------------------------
     Each takes (svg, k, c): the icon's svg, its original child shapes (in
     the order of js/icons.js) and the toolbox. Returns its length in ms. */

  var ICON = {};

  /* School: the door lights up, then dims. */
  ICON.LuSchool = function (svg, k, c) {
    var door = k[0], rest = strokeOf(door), a = c.accent, D = 2000;
    var glow = c.shape(svg, 'path', { d: 'M14 22v-4a2 2 0 1 0-4 0v4z', fill: a, stroke: 'none' }, true);
    c.anim(door, [{ offset: 0, stroke: rest }, { offset: .3, stroke: a }, { offset: .68, stroke: a }, { offset: 1, stroke: rest }], D);
    c.anim(glow, [{ offset: 0, opacity: 0 }, { offset: .32, opacity: .55 }, { offset: .66, opacity: .55 }, { offset: 1, opacity: 0 }], D);
    return D;
  };

  /* House: a warm light comes on inside, then fades. */
  ICON.LuHouse = function (svg, k, c) {
    var door = k[0], rest = strokeOf(door), a = c.accent, D = 2200;
    var halo = c.shape(svg, 'circle', { cx: 12, cy: 15.5, r: 5, fill: a, stroke: 'none' }, true);
    var lamp = c.shape(svg, 'rect', { x: 9, y: 12, width: 6, height: 9, rx: 1, fill: a, stroke: 'none' }, true);
    c.anim(door, [{ offset: 0, stroke: rest }, { offset: .3, stroke: a }, { offset: .7, stroke: a }, { offset: 1, stroke: rest }], D);
    c.anim(lamp, [{ offset: 0, opacity: 0 }, { offset: .3, opacity: .7 }, { offset: .68, opacity: .7 }, { offset: 1, opacity: 0 }], D);
    c.anim(halo, [
      { offset: 0, opacity: 0, transform: scl(.5, 12, 15.5) },
      { offset: .36, opacity: .2, transform: scl(1, 12, 15.5) },
      { offset: .66, opacity: .2, transform: scl(1.08, 12, 15.5) },
      { offset: 1, opacity: 0, transform: scl(1.2, 12, 15.5) }
    ], D);
    return D;
  };

  /* Question mark: tilts and bobs, puzzled. */
  ICON.LuCircleHelp = function (svg, k, c) {
    var D = 2000, dot = k[2], rest = strokeOf(dot);
    c.anim(svg, [
      { offset: 0, transform: 'translateY(0px) rotate(0deg)' },
      { offset: .22, transform: 'translateY(-3px) rotate(-12deg)' },
      { offset: .48, transform: 'translateY(0px) rotate(9deg)' },
      { offset: .72, transform: 'translateY(-2px) rotate(-5deg)' },
      { offset: 1, transform: 'translateY(0px) rotate(0deg)' }
    ], D);
    c.anim(dot, [{ offset: 0, stroke: rest }, { offset: .3, stroke: c.accent }, { offset: .7, stroke: c.accent }, { offset: 1, stroke: rest }], D);
    return D;
  };

  /* Camera: a recording dot blinks twice. */
  ICON.LuVideo = function (svg, k, c) {
    var D = 1900;
    var dot = c.shape(svg, 'circle', { cx: 5.7, cy: 9.7, r: 1.45, fill: c.accent, stroke: 'none' });
    c.anim(dot, [
      { offset: 0, opacity: 0 }, { offset: .1, opacity: 1 }, { offset: .36, opacity: 1 }, { offset: .46, opacity: 0 },
      { offset: .56, opacity: 0 }, { offset: .66, opacity: 1 }, { offset: .88, opacity: 1 }, { offset: 1, opacity: 0 }
    ], D);
    return D;
  };

  /* Layers: lift apart and settle back. */
  ICON.LuLayers = function (svg, k, c) {
    var D = 1900;
    function f(y) {
      return [
        { offset: 0, transform: mov(0, 0), easing: EASE },
        { offset: .42, transform: mov(0, y) },
        { offset: .58, transform: mov(0, y), easing: EASE },
        { offset: 1, transform: mov(0, 0) }
      ];
    }
    c.anim(k[0], f(-2.2), D);   /* top sheet */
    c.anim(k[1], f(2), D);      /* bottom sheet */
    return D;
  };

  /* Message: the lines clear, three typing dots, the lines come back. */
  ICON.LuMessageSquareText = function (svg, k, c) {
    var D = 2600, i;
    [k[1], k[2]].forEach(function (ln, n) {
      var L = lengthOf(ln);
      if (!L) return;
      var back = .7 + n * .08;
      c.anim(ln, [
        mix({ offset: 0 }, dash(L, 0, true)),
        mix({ offset: .12 }, dash(L, L + 1, true)),
        mix({ offset: back, easing: EASE }, dash(L, L + 1, true)),
        mix({ offset: Math.min(1, back + .22) }, dash(L, 0, true)),
        mix({ offset: 1 }, dash(L, 0, true))
      ], D);
    });
    for (i = 0; i < 3; i++) {
      var s = .14 + i * .08;
      var d = c.shape(svg, 'circle', { cx: 8 + i * 4, cy: 10, r: 1, fill: c.accent, stroke: 'none' });
      c.anim(d, [
        { offset: 0, opacity: 0, transform: mov(0, 0) },
        { offset: s, opacity: 0, transform: mov(0, .8) },
        { offset: s + .07, opacity: 1, transform: mov(0, -1.3) },
        { offset: s + .15, opacity: 1, transform: mov(0, 0) },
        { offset: s + .23, opacity: 1, transform: mov(0, -1) },
        { offset: s + .31, opacity: 1, transform: mov(0, 0) },
        { offset: .62, opacity: 1, transform: mov(0, 0) },
        { offset: .7, opacity: 0, transform: mov(0, 0) },
        { offset: 1, opacity: 0, transform: mov(0, 0) }
      ], D);
    }
    return D;
  };

  /* Notebook: the pen writes a short accent line, lifts, the line wipes. */
  ICON.LuNotebookPen = function (svg, k, c) {
    var D = 2600, pen = k[5];
    var line = c.shape(svg, 'path', { d: 'M8 15.6h6.4', fill: 'none', stroke: c.accent });
    var L = 6.4, x0 = -4.2, x1 = 2.2, y = 3.8;
    function at(t) { return x0 + (x1 - x0) * t; }
    c.anim(pen, [
      { offset: 0, transform: mov(0, 0), easing: EASE },
      { offset: .2, transform: mov(x0, y), easing: 'linear' },
      { offset: .28, transform: mov(at(.2), y - .7), easing: 'linear' },
      { offset: .36, transform: mov(at(.4), y), easing: 'linear' },
      { offset: .44, transform: mov(at(.6), y - .7), easing: 'linear' },
      { offset: .52, transform: mov(at(.8), y), easing: 'linear' },
      { offset: .6, transform: mov(x1, y - .3), easing: EASE },
      { offset: .82, transform: mov(0, 0) },
      { offset: 1, transform: mov(0, 0) }
    ], D);
    c.anim(line, [
      mix({ offset: 0, opacity: 0, easing: 'linear' }, dash(L, L + 1)),
      mix({ offset: .2, opacity: 1, easing: 'linear' }, dash(L, L + 1)),
      mix({ offset: .6, opacity: 1 }, dash(L, 0)),
      mix({ offset: .82, opacity: 1 }, dash(L, 0)),
      mix({ offset: 1, opacity: 0 }, dash(L, 0))
    ], D);
    return D;
  };

  /* Landmark: the columns light up left to right. */
  ICON.LuLandmark = function (svg, k, c) {
    var each = 820, step = 210, i;
    for (i = 0; i < 4; i++) {
      var col = k[1 + i], rest = strokeOf(col);
      c.anim(col, [{ offset: 0, stroke: rest }, { offset: .35, stroke: c.accent }, { offset: .6, stroke: c.accent }, { offset: 1, stroke: rest }], each, { delay: i * step });
    }
    return each + 3 * step;
  };

  /* Two people: one leans in and nods, the other answers. */
  ICON.LuUsers = function (svg, k, c) {
    var D = 2100;
    c.anim(k[1], [
      { offset: 0, transform: rot(0, 9, 14) },
      { offset: .24, transform: rot(11, 9, 14) },
      { offset: .38, transform: rot(6, 9, 14) },
      { offset: .52, transform: rot(11, 9, 14) },
      { offset: .8, transform: rot(0, 9, 14) },
      { offset: 1, transform: rot(0, 9, 14) }
    ], D);
    c.anim(k[3], [
      { offset: 0, transform: rot(0, 16, 14) },
      { offset: .4, transform: rot(0, 16, 14) },
      { offset: .62, transform: rot(-9, 16, 14) },
      { offset: .92, transform: rot(0, 16, 14) },
      { offset: 1, transform: rot(0, 16, 14) }
    ], D);
    return D;
  };

  /* Calendar: two day cells tick on, then clear. */
  ICON.LuCalendarDays = function (svg, k, c) {
    var D = 2000;
    [[k[5], .08], [k[9], .3]].forEach(function (p) {
      var cell = p[0], on = p[1], rest = strokeOf(cell);
      c.anim(cell, [
        { offset: 0, stroke: rest, strokeWidth: '1.5px' },
        { offset: on, stroke: rest, strokeWidth: '1.5px', easing: EASE },
        { offset: on + .14, stroke: c.accent, strokeWidth: '3.4px' },
        { offset: on + .26, stroke: c.accent, strokeWidth: '2.8px' },
        { offset: .78, stroke: c.accent, strokeWidth: '2.8px' },
        { offset: .96, stroke: rest, strokeWidth: '1.5px' },
        { offset: 1, stroke: rest, strokeWidth: '1.5px' }
      ], D);
    });
    return D;
  };

  /* One person: a small friendly nod. */
  ICON.LuUserRound = function (svg, k, c) {
    var D = 1500;
    c.anim(k[0], [
      { offset: 0, transform: mov(0, 0) },
      { offset: .2, transform: mov(0, 1.5) },
      { offset: .42, transform: mov(0, 0) },
      { offset: .6, transform: mov(0, 1.1) },
      { offset: .86, transform: mov(0, 0) },
      { offset: 1, transform: mov(0, 0) }
    ], D);
    return D;
  };

  /* Subscription arrows: one full turn. */
  ICON.LuRepeat = function (svg, k, c) {
    var D = 1700;
    c.anim(svg, [{ offset: 0, transform: 'rotate(0deg)', easing: 'cubic-bezier(.65,0,.25,1)' }, { offset: 1, transform: 'rotate(360deg)' }], D);
    return D;
  };

  /* Server: a gold status light on the top unit blinks on, off, on. */
  ICON.LuServer = function (svg, k, c) {
    var D = 2100, led = k[2], rest = strokeOf(led), g = c.gold;
    var glow = c.shape(svg, 'circle', { cx: 6, cy: 6, r: 2.7, fill: g, stroke: 'none' }, true);
    c.anim(led, [
      { offset: 0, stroke: rest, strokeWidth: '1.5px' },
      { offset: .1, stroke: g, strokeWidth: '2.8px' },
      { offset: .34, stroke: g, strokeWidth: '2.8px' },
      { offset: .44, stroke: rest, strokeWidth: '1.5px' },
      { offset: .54, stroke: rest, strokeWidth: '1.5px' },
      { offset: .64, stroke: g, strokeWidth: '2.8px' },
      { offset: .86, stroke: g, strokeWidth: '2.8px' },
      { offset: 1, stroke: rest, strokeWidth: '1.5px' }
    ], D);
    c.anim(glow, [
      { offset: 0, opacity: 0 }, { offset: .1, opacity: .3 }, { offset: .34, opacity: .3 }, { offset: .44, opacity: 0 },
      { offset: .54, opacity: 0 }, { offset: .64, opacity: .3 }, { offset: .86, opacity: .3 }, { offset: 1, opacity: 0 }
    ], D);
    return D;
  };

  /* Target: a dot flies in from the upper right, hits the centre, a ring ripples out. */
  ICON.LuTarget = function (svg, k, c) {
    var D = 2400, a = c.accent, bull = k[2], rest = strokeOf(bull), i;
    var dot = c.shape(svg, 'circle', { cx: 12, cy: 12, r: 1.7, fill: a, stroke: 'none' });
    var ring = c.shape(svg, 'circle', { cx: 12, cy: 12, r: 2, fill: 'none', stroke: a });
    c.anim(dot, [
      { offset: 0, opacity: 0, transform: mov(15, -15), easing: 'cubic-bezier(.55,0,.9,.6)' },
      { offset: .06, opacity: 1, transform: mov(14.4, -14.4), easing: 'cubic-bezier(.55,0,.9,.6)' },
      { offset: .3, opacity: 1, transform: mov(0, 0) },
      { offset: .8, opacity: 1, transform: mov(0, 0) },
      { offset: 1, opacity: 0, transform: mov(0, 0) }
    ], D);
    /* the ring grows while its stroke is thinned to keep the same weight */
    var frames = [{ offset: 0, opacity: 0, transform: scl(1, 12, 12), strokeWidth: '1.2px', easing: 'linear' },
                  { offset: .3, opacity: .95, transform: scl(1, 12, 12), strokeWidth: '1.2px', easing: 'linear' }];
    for (i = 1; i <= 6; i++) {
      var p = i / 6, e = 1 - Math.pow(1 - p, 2.2), s = 1 + 4.6 * e;
      frames.push({ offset: .3 + .46 * p, opacity: .95 * (1 - p), transform: scl(s, 12, 12), strokeWidth: (1.2 / s).toFixed(3) + 'px', easing: 'linear' });
    }
    frames.push({ offset: 1, opacity: 0, transform: scl(5.6, 12, 12), strokeWidth: '.21px' });
    c.anim(ring, frames, D);
    c.anim(bull, [{ offset: 0, stroke: rest }, { offset: .29, stroke: rest }, { offset: .33, stroke: a }, { offset: .8, stroke: a }, { offset: 1, stroke: rest }], D);
    c.anim(svg, [
      { offset: 0, transform: 'scale(1)' }, { offset: .3, transform: 'scale(1)', easing: 'ease-out' },
      { offset: .35, transform: 'scale(.955)', easing: EASE }, { offset: .6, transform: 'scale(1)' }, { offset: 1, transform: 'scale(1)' }
    ], D);
    return D;
  };

  /* Handshake: a short shake. */
  ICON.LuHandshake = function (svg, k, c) {
    var D = 1300;
    c.anim(svg, [
      { offset: 0, transform: 'translateY(0px) rotate(0deg)' },
      { offset: .16, transform: 'translateY(-2px) rotate(-7deg)' },
      { offset: .34, transform: 'translateY(1.5px) rotate(6deg)' },
      { offset: .52, transform: 'translateY(-1.5px) rotate(-5deg)' },
      { offset: .7, transform: 'translateY(1px) rotate(3deg)' },
      { offset: 1, transform: 'translateY(0px) rotate(0deg)' }
    ], D);
    return D;
  };

  /* Graduation cap: the cap tips and the tassel swings. */
  ICON.LuGraduationCap = function (svg, k, c) {
    var D = 2200;
    c.anim(svg, [
      { offset: 0, transform: 'rotate(0deg)' }, { offset: .18, transform: 'rotate(-6deg)' },
      { offset: .45, transform: 'rotate(0deg)' }, { offset: 1, transform: 'rotate(0deg)' }
    ], D);
    c.anim(k[1], [
      { offset: 0, transform: rot(0, 22, 10) },
      { offset: .22, transform: rot(20, 22, 10) },
      { offset: .44, transform: rot(-13, 22, 10) },
      { offset: .64, transform: rot(8, 22, 10) },
      { offset: .82, transform: rot(-3, 22, 10) },
      { offset: 1, transform: rot(0, 22, 10) }
    ], D);
    return D;
  };

  /* Clipboard: the tick redraws itself. */
  ICON.LuClipboardCheck = function (svg, k, c) {
    redraw(c, k[2], 1800);
    return 1800;
  };

  /* Pencil: the underline redraws while the pencil slides along with it. */
  ICON.LuPencilLine = function (svg, k, c) {
    var D = 2300, line = k[0], L = lengthOf(line), rest = strokeOf(line), a = c.accent;
    if (L) {
      c.anim(line, [
        mix({ offset: 0, stroke: rest }, dash(L, 0)),
        mix({ offset: .15, stroke: a }, dash(L, L + 1)),
        mix({ offset: .22, stroke: a, easing: 'linear' }, dash(L, L + 1)),
        mix({ offset: .62, stroke: a }, dash(L, 0)),
        mix({ offset: .84, stroke: a }, dash(L, 0)),
        mix({ offset: 1, stroke: rest }, dash(L, 0))
      ], D);
    }
    var slide = [
      { offset: 0, transform: mov(0, 0) },
      { offset: .22, transform: mov(0, 0), easing: 'linear' },
      { offset: .32, transform: mov(1.2, -.6), easing: 'linear' },
      { offset: .42, transform: mov(2.4, 0), easing: 'linear' },
      { offset: .52, transform: mov(3.6, -.6), easing: 'linear' },
      { offset: .62, transform: mov(4.8, 0), easing: EASE },
      { offset: .86, transform: mov(0, 0) },
      { offset: 1, transform: mov(0, 0) }
    ];
    c.anim(k[1], slide, D);
    c.anim(k[2], slide.map(function (f) { return mix({}, f); }), D);
    return D;
  };

  /* Paper plane: flies off up and to the right, comes back from the lower left. */
  ICON.LuSend = function (svg, k, c) {
    var D = 2300, s = parseFloat(getComputedStyle(svg).fontSize) || 64;
    function tf(x, y, z) { return 'translate(' + (x * s).toFixed(1) + 'px,' + (y * s).toFixed(1) + 'px) scale(' + z + ')'; }
    c.anim(svg, [
      { offset: 0, opacity: 1, transform: tf(0, 0, 1), easing: 'ease-out' },
      { offset: .14, opacity: 1, transform: tf(-.07, .07, 1), easing: 'cubic-bezier(.5,0,.8,.4)' },
      { offset: .4, opacity: 0, transform: tf(.55, -.55, .72), easing: 'steps(1, end)' },
      { offset: .56, opacity: 0, transform: tf(-.5, .5, .72), easing: EASE },
      { offset: .92, opacity: 1, transform: tf(0, 0, 1) },
      { offset: 1, opacity: 1, transform: tf(0, 0, 1) }
    ], D);
    return D;
  };

  /* Phone: a tiny buzz and a notification dot. */
  ICON.LuSmartphone = function (svg, k, c) {
    var D = 2200, i, frames = [{ offset: 0, transform: 'translateX(0px) rotate(0deg)' }];
    for (i = 1; i <= 8; i++) {
      var sgn = i % 2 ? 1 : -1, amp = i > 6 ? .5 : 1;
      frames.push({ offset: .04 + i * .045, transform: 'translateX(' + (sgn * 1.6 * amp) + 'px) rotate(' + (sgn * 2.4 * amp) + 'deg)' });
    }
    frames.push({ offset: .46, transform: 'translateX(0px) rotate(0deg)' });
    frames.push({ offset: 1, transform: 'translateX(0px) rotate(0deg)' });
    c.anim(svg, frames, D, { ease: 'linear' });
    var dot = c.shape(svg, 'circle', { cx: 18.6, cy: 3.6, r: 2.3, fill: c.accent, stroke: 'none' });
    c.anim(dot, [
      { offset: 0, opacity: 0, transform: scl(0, 18.6, 3.6) },
      { offset: .08, opacity: 1, transform: scl(0, 18.6, 3.6), easing: EASE },
      { offset: .24, opacity: 1, transform: scl(1.25, 18.6, 3.6) },
      { offset: .34, opacity: 1, transform: scl(1, 18.6, 3.6) },
      { offset: .8, opacity: 1, transform: scl(1, 18.6, 3.6) },
      { offset: .96, opacity: 0, transform: scl(.2, 18.6, 3.6) },
      { offset: 1, opacity: 0, transform: scl(.2, 18.6, 3.6) }
    ], D);
    return D;
  };

  /* Shield: the tick redraws and the shield pulses once. */
  ICON.LuShieldCheck = function (svg, k, c) {
    var D = 1900;
    redraw(c, k[1], D);
    c.anim(svg, [
      { offset: 0, transform: 'scale(1)' }, { offset: .4, transform: 'scale(1)', easing: EASE },
      { offset: .62, transform: 'scale(1.07)' }, { offset: .9, transform: 'scale(1)' }, { offset: 1, transform: 'scale(1)' }
    ], D);
    return D;
  };

  /* Wallet: a coin drops in. */
  ICON.LuWallet = function (svg, k, c) {
    var D = 2000;
    var coin = c.shape(svg, 'circle', { cx: 12, cy: 0, r: 2.1, fill: c.accent, stroke: 'none' }, true);
    c.anim(coin, [
      { offset: 0, opacity: 0, transform: mov(0, -7), easing: 'linear' },
      { offset: .08, opacity: 1, transform: mov(0, -7), easing: 'cubic-bezier(.5,0,.9,.55)' },
      { offset: .4, opacity: 1, transform: mov(0, 2.5), easing: 'linear' },
      { offset: .5, opacity: 0, transform: mov(0, 6) },
      { offset: 1, opacity: 0, transform: mov(0, 6) }
    ], D);
    c.anim(svg, [
      { offset: 0, transform: 'translateY(0px)' }, { offset: .42, transform: 'translateY(0px)', easing: 'ease-out' },
      { offset: .52, transform: 'translateY(2.5px)', easing: EASE }, { offset: .8, transform: 'translateY(0px)' }, { offset: 1, transform: 'translateY(0px)' }
    ], D);
    return D;
  };

  /* ---------- extras that are not icons -------------------------------- */

  var EXTRA = {};

  /* Slide 2: the five empty weekday dots pulse one after another. */
  EXTRA.days = {
    slide: 'why',
    run: function (sec, c) {
      var dots = sec.querySelectorAll('.days .day.off .dot'), each = 760, step = 180, i;
      if (!dots.length) return 0;
      for (i = 0; i < dots.length; i++) {
        var rest = getComputedStyle(dots[i]).borderTopColor;
        c.anim(dots[i], [
          { offset: 0, transform: 'scale(1)', borderColor: rest },
          { offset: .45, transform: 'scale(1.12)', borderColor: c.paper || rest },
          { offset: 1, transform: 'scale(1)', borderColor: rest }
        ], each, { delay: i * step });
      }
      return each + (dots.length - 1) * step;
    }
  };

  /* Slide 5: the three Ta'allam dots pulse one, two, three. */
  EXTRA.dots = {
    slide: 'usp',
    run: function (sec, c) {
      var m = sec.querySelectorAll('.us .mk.on'), each = 900, step = 380, i;
      if (!m.length) return 0;
      for (i = 0; i < m.length; i++) {
        c.anim(m[i], [
          { offset: 0, transform: 'scale(1)' }, { offset: .4, transform: 'scale(1.1)' }, { offset: 1, transform: 'scale(1)' }
        ], each, { delay: i * step });
        c.anim(m[i], [
          { offset: 0, opacity: 0, transform: 'scale(1)' },
          { offset: .25, opacity: .55, transform: 'scale(1.1)', easing: 'ease-out' },
          { offset: 1, opacity: 0, transform: 'scale(1.75)' }
        ], each + 300, { delay: i * step, pseudo: '::after' });
      }
      return each + 300 + (m.length - 1) * step;
    }
  };

  /* Slide 6: a very soft sheen across the black card's selling-point pill. */
  EXTRA.sheen = {
    slide: 'plans',
    run: function (sec, c) {
      var pill = sec.querySelector('.card.dark .pill'), D = 2000;
      if (!pill) return 0;
      var band = c.box(pill, 'idle-sheen');
      c.anim(band, [
        { offset: 0, opacity: 0, transform: 'translateX(0%)' },
        { offset: .3, opacity: .3, transform: 'translateX(70%)' },
        { offset: .7, opacity: .3, transform: 'translateX(163%)' },
        { offset: 1, opacity: 0, transform: 'translateX(233%)' }
      ], D, { ease: 'linear' });
      return D;
    }
  };

  /* Slide 7: the big "2" card takes one very soft breath. */
  EXTRA.breath = {
    slide: 'money',
    run: function (sec, c) {
      var card = sec.querySelector('.card-wrap .card'), D = 2600;
      if (!card) return 0;
      c.anim(card, [{ offset: 0, transform: 'scale(1)' }, { offset: .5, transform: 'scale(1.015)' }, { offset: 1, transform: 'scale(1)' }], D);
      return D;
    }
  };

  /* Slide 8: a pulse travels down the growth line and each dot answers. */
  EXTRA.pulse = {
    slide: 'growth',
    run: function (sec, c) {
      var line = sec.querySelector('.gline'), dots = sec.querySelectorAll('.step .dot');
      if (!line || !dots.length) return 0;
      var travel = 1700, H = line.offsetHeight || 352, bar = 44, i;
      var a = accentOf(line);
      var p = c.box(line, 'idle-pulse');
      c.anim(p, [
        { offset: 0, opacity: 0, transform: 'translateY(0px)' },
        { offset: .1, opacity: 1, transform: 'translateY(' + ((H - bar) * .1).toFixed(1) + 'px)' },
        { offset: .9, opacity: 1, transform: 'translateY(' + ((H - bar) * .9).toFixed(1) + 'px)' },
        { offset: 1, opacity: 0, transform: 'translateY(' + (H - bar) + 'px)' }
      ], travel, { ease: 'linear' });
      var gap = dots.length > 1 ? H / (dots.length - 1) : H;
      for (i = 0; i < dots.length; i++) {
        var when = Math.max(0, Math.min(1, (gap * i - bar / 2) / (H - bar))) * travel;
        var last = i === dots.length - 1, bg = getComputedStyle(dots[i]).backgroundColor;
        c.anim(dots[i], [
          { offset: 0, transform: 'scale(1)', backgroundColor: bg },
          { offset: .4, transform: 'scale(1.2)', backgroundColor: a },
          { offset: 1, transform: 'scale(1)', backgroundColor: bg }
        ], 640, { delay: when });
        if (last) {
          c.anim(dots[i], [
            { offset: 0, opacity: .8, transform: 'scale(1)', easing: 'ease-out' },
            { offset: 1, opacity: 0, transform: 'scale(2.3)' }
          ], 900, { delay: when + 120, pseudo: '::after' });
        }
      }
      return travel + 1050;
    }
  };

  /* ---------- naming the icons ----------------------------------------- */

  function signature(svg) {
    var out = [], kids = svg.children, i, j, n, at;
    for (i = 0; i < kids.length; i++) {
      n = kids[i];
      if (n.classList && n.classList.contains('idle-fx')) continue;
      at = [];
      for (j = 0; j < n.attributes.length; j++) {
        if (n.attributes[j].name === 'class' || n.attributes[j].name === 'style') continue;
        at.push(n.attributes[j].name + '=' + n.attributes[j].value);
      }
      at.sort();
      out.push(n.tagName.toLowerCase() + '[' + at.join(',') + ']');
    }
    return out.join('|');
  }
  var known = null;
  function knownIcons() {
    if (known) return known;
    known = {};
    var src = window.ICONS || {}, tmp = doc.createElement('div'), name, svg;
    for (name in src) {
      if (!Object.prototype.hasOwnProperty.call(src, name)) continue;
      try {
        tmp.innerHTML = src[name];
        svg = tmp.querySelector('svg');
        if (svg) known[signature(svg)] = name;
      } catch (e) { /* ignore */ }
    }
    tmp.innerHTML = '';
    return known;
  }
  function tag(sec) {
    var list = sec.querySelectorAll('.ico:not([data-ico])'), map = knownIcons(), i, svg, name;
    for (i = 0; i < list.length; i++) {
      svg = list[i].querySelector('svg');
      name = svg ? map[signature(svg)] : '';
      list[i].setAttribute('data-ico', name || '');
      if (name) list[i].classList.add('idle-ico');
    }
  }

  /* ---------- the cast of one slide ------------------------------------ */

  function originals(svg) {
    var out = [], kids = svg.children, i;
    for (i = 0; i < kids.length; i++) if (!(kids[i].classList && kids[i].classList.contains('idle-fx'))) out.push(kids[i]);
    return out;
  }
  function iconActor(span) {
    var name = span.getAttribute('data-ico'), fn = ICON[name];
    if (!fn) return null;
    return {
      name: name,
      run: function () {
        var svg = span.querySelector('svg');
        if (!svg) return 0;
        return fn(svg, originals(svg), new Ctx(span));
      }
    };
  }
  function cast(sec) {
    var out = [], n = sec.getAttribute('data-n'), id = sec.getAttribute('data-id'), key, i;
    if (n === '1' || n === '11' || id === 'cover' || id === 'close') return out;   /* left still */
    tag(sec);
    var spans = sec.querySelectorAll('.ico[data-ico]');
    for (i = 0; i < spans.length; i++) {
      var a = iconActor(spans[i]);
      if (a) out.push(a);
    }
    for (key in EXTRA) {
      if (!Object.prototype.hasOwnProperty.call(EXTRA, key) || EXTRA[key].slide !== id) continue;
      (function (k, ex) {
        out.push({ name: k, run: function () { return ex.run(sec, new Ctx(sec)); } });
      })(key, EXTRA[key]);
    }
    return out;
  }

  /* ---------- the idle loop -------------------------------------------- */

  var watch = null;      /* the slide being watched */
  var readyAt = 0;       /* when its builds were first seen complete */
  var running = false, hold = false;
  var actors = [], cycleTimer = 0;

  function playActor(a) {
    clearFx();
    var d = 0;
    try { d = a.run() || 0; } catch (e) { clearFx(); d = 0; }
    return d;
  }
  function step(i) {
    if (!running || !actors.length) return;
    var d = playActor(actors[i % actors.length]);
    var gap = actors.length > 1 ? 1100 + Math.random() * 800 : 2600 + Math.random() * 800;
    cycleTimer = setTimeout(function () {
      clearFx();
      cycleTimer = setTimeout(function () { step(i + 1); }, gap);
    }, d + 60);
  }
  function startIdle(sec) {
    stopIdle();
    actors = cast(sec);
    if (!actors.length) return false;
    running = true;
    step(0);
    return true;
  }
  function stopIdle() {
    clearTimeout(cycleTimer);
    cycleTimer = 0;
    running = false;
    actors = [];
    clearFx();
  }

  function currentSection() {
    return stage.querySelector('.slide.active:not(.leaving)');
  }
  function buildsDone(sec) {
    return !sec.querySelector('[data-build]:not(.in)');
  }
  /* stay out of the way while the page is hidden or text is being edited */
  function blocked() {
    return doc.hidden || !!T.editing || root.classList.contains('editing') || !!stage.querySelector('[contenteditable=""], [contenteditable="true"], [contenteditable="plaintext-only"]');
  }
  function check() {
    var sec = currentSection();
    if (sec !== watch) {
      stopIdle();
      watch = sec;
      readyAt = 0;
      hold = false;
    }
    if (!sec) return;
    if (!buildsDone(sec) || blocked()) {
      stopIdle();
      readyAt = 0;
      return;
    }
    var now = Date.now();
    if (!readyAt) readyAt = now;
    if (!running && !hold && now - readyAt >= START_AFTER) startIdle(sec);
  }

  setInterval(check, POLL);
  if (window.MutationObserver) {
    try {
      new MutationObserver(check).observe(stage, { attributes: true, subtree: true, attributeFilter: ['class', 'contenteditable'] });
      new MutationObserver(check).observe(root, { attributes: true, attributeFilter: ['class'] });
    } catch (e) { /* the poll still covers it */ }
  }
  doc.addEventListener('visibilitychange', check);
  check();

  /* ---------- debug helper --------------------------------------------- */

  /* play('LuTarget')        plays that icon (or extra) once on the current slide
     play('LuTarget', 0.4)   the same, frozen at 40% of its length, for a screenshot
     start() / stop()        force idle on now / stop it until the slide changes */
  api.play = function (name, at) {
    var sec = currentSection();
    if (!sec) return false;
    stopIdle();
    hold = true;
    var list = cast(sec), i, a = null;
    for (i = 0; i < list.length; i++) if (list[i].name === name) { a = list[i]; break; }
    if (!a) return false;
    var d = playActor(a);
    if (typeof at === 'number') {
      for (i = 0; i < fxAnims.length; i++) {
        try { fxAnims[i].pause(); fxAnims[i].currentTime = at * d; } catch (e) { /* ignore */ }
      }
    } else {
      cycleTimer = setTimeout(clearFx, d + 60);
    }
    return d;
  };
  api.start = function () {
    var sec = currentSection();
    hold = false;
    return !!sec && startIdle(sec);
  };
  api.stop = function () {
    stopIdle();
    hold = true;
    return true;
  };
  api.names = function () {
    var sec = currentSection(), list = sec ? cast(sec) : [];
    return list.map(function (a) { return a.name; });
  };
  api.state = function () {
    return { running: running, hold: hold, anims: fxAnims.length, nodes: fxNodes.length, left: doc.querySelectorAll('.idle-fx').length };
  };
})();
