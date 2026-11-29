/* Ta’allam deck: slides 1 to 6 (SLIDES-A).
   Positions come from ref/build8.js: inches x 160 = stage px, pt x 2.22 = px. */
(function () {
  'use strict';
  var SLIDES = (window.TAALLAM_SLIDES = window.TAALLAM_SLIDES || []);
  var ICONS = window.ICONS || {};
  var EASE = 'cubic-bezier(.2,.8,.2,1)';

  function ico(name) { return '<span class="ico" aria-hidden="true">' + (ICONS[name] || '') + '</span>'; }
  function sel(id) { return '.slide[data-id="' + id + '"]'; }

  /* Shared pieces, scoped per slide. Base state is always the final, visible state;
     motion only comes from keyframes with a backwards fill, so reduced motion shows everything. */
  function common(id) {
    var S = sel(id);
    return `
${S} .ico{display:flex;align-items:center;justify-content:center;flex:none;line-height:1}
${S} .ico svg{display:block;stroke-width:1.5}
${S} .in .ico svg *, ${S} .in.ico svg *{animation:${id}-draw 1.1s ${EASE} backwards;animation-delay:var(--d,0s)}
@keyframes ${id}-draw{from{stroke-dasharray:120;stroke-dashoffset:120}to{stroke-dasharray:120;stroke-dashoffset:0}}
@keyframes ${id}-rise{from{opacity:0;transform:translateY(26px)}to{opacity:1;transform:none}}
@keyframes ${id}-fade{from{opacity:0}to{opacity:1}}
@media (prefers-reduced-motion: reduce){
${S} *:not(.logo-hero):not(.logo-hero *):not(.count), ${S} *::before, ${S} *::after{animation:none !important}
}`;
  }

  /* ───────────────────────── 1  Cover ───────────────────────── */
  (function () {
    var id = 'cover', S = sel(id);
    var word = 'Ta’allam';
    var letters = word.split('').map(function (c, i) {
      return '<span class="ch" style="--i:' + i + '">' + c + '</span>';
    }).join('');
    SLIDES.push({
      n: 1, id: id, theme: 'black', title: '',
      html: `
<div class="logo-hero" style="left:696px;top:136px;width:208px;height:208px"><img src="img/logo.png" alt="Ta’allam logo"></div>
<h1 class="wm" data-build="1" aria-label="${word}"><span class="wm-mask" aria-hidden="true">${letters}</span></h1>
<div class="wm-line" aria-hidden="true"></div>`,
      css: `
${S} .wm{position:absolute;left:96px;top:368px;width:1408px;height:184px;margin:0;display:flex;align-items:center;justify-content:center;
  font-family:var(--font);font-size:142px;font-weight:700;line-height:1;color:var(--paper);letter-spacing:-.01em;white-space:nowrap}
${S} .wm-mask{display:inline-block;overflow:hidden;line-height:1.16;padding:0 .06em}
${S} .ch{display:inline-block;will-change:transform}
${S} .wm.in .ch{animation:cover-rise 1s ${EASE} both;animation-delay:calc(.12s + var(--i) * .075s)}
@keyframes cover-rise{from{transform:translateY(112%)}to{transform:none}}
${S} .wm-line{position:absolute;left:560px;top:574px;width:480px;height:2px;background:var(--gold);opacity:0;transform-origin:50% 50%}
${S} .wm.in + .wm-line{animation:cover-line 2.4s ${EASE} 1.05s both}
@keyframes cover-line{0%{opacity:1;transform:scaleX(0)}45%{opacity:1;transform:scaleX(1)}70%{opacity:1;transform:scaleX(1)}100%{opacity:0;transform:scaleX(1)}}
@media (prefers-reduced-motion: reduce){
${S} .wm .ch, ${S} .wm-line{animation:none !important}
}`
    });
  })();

  /* ───────────────────────── 2  Our why ───────────────────────── */
  (function () {
    var id = 'why', S = sel(id);
    var days = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    var dots = days.map(function (d, i) {
      return '<div class="day ' + (i < 2 ? 'on' : 'off') + '" style="--i:' + i + '"><span class="dot"></span><span class="dl">' + d + '</span></div>';
    }).join('');
    SLIDES.push({
      n: 2, id: id, theme: 'white', title: 'Our why',
      html: `
<div class="panel" aria-hidden="true"><span class="disc"></span></div>
<div class="belief" data-build="1">A child’s Quran learning should not stop at the mosque door.</div>
<div class="five" data-build="2"><span class="count" data-count-to="5">5</span> days</div>
<div class="five-label" data-build="2">between lessons, every week</div>
<div class="days" data-build="2">${dots}</div>
<div class="row r1" data-build="3">${ico('LuSchool')}<div class="tx">Madrasa is <span class="accent">Saturday and Sunday</span>. The teacher hears each pupil read and corrects the words they misread.</div></div>
<div class="row r2" data-build="4">${ico('LuHouse')}<div class="tx">Then <span class="accent">Monday to Friday</span>: five days with no teacher.</div></div>
<div class="row r3" data-build="5">${ico('LuCircleHelp')}<div class="tx">Families <span class="accent">do not know which words</span> to practise.</div></div>`,
      css: common(id) + `
${S} .panel{position:absolute;left:944px;top:0;width:656px;height:900px;background:var(--ink)}
${S}.active .panel{animation:why-panel 1s ${EASE} both}
@keyframes why-panel{from{clip-path:inset(0 0 0 100%)}to{clip-path:inset(0 0 0 0)}}
${S} .disc{position:absolute;left:474px;top:48px;width:96px;height:96px;border-radius:50%;background:var(--paper)}
${S} .belief{position:absolute;left:96px;top:176px;width:800px;font-family:var(--font);font-size:50px;font-weight:700;line-height:1.3;color:var(--ink)}
${S} .row{position:absolute;left:96px;width:784px;display:flex;align-items:center;gap:38px;color:var(--ink)}
${S} .row .ico{font-size:74px;width:74px;height:74px}
${S} .row .tx{font-family:var(--font);font-size:28px;line-height:1.3}
${S} .r1{top:392px;height:128px}
${S} .r2{top:536px;height:112px}
${S} .r3{top:664px;height:112px}
${S} .five{position:absolute;left:944px;top:216px;width:656px;height:176px;display:flex;align-items:center;justify-content:center;white-space:pre;
  font-family:var(--font);font-size:132px;font-weight:700;line-height:1;color:var(--gold);font-variant-numeric:tabular-nums}
${S} .five-label{position:absolute;left:944px;top:387px;width:656px;height:64px;display:flex;align-items:center;justify-content:center;
  font-family:var(--font);font-size:32px;color:var(--paper)}
${S} .days{position:absolute;left:982.4px;top:552px;display:flex}
${S} .day{width:83.2px;display:flex;flex-direction:column;align-items:center}
${S} .dot{box-sizing:border-box;width:57.6px;height:57.6px;border-radius:50%;border:3px solid var(--grey)}
${S} .dl{margin-top:13px;font-family:var(--font);font-size:22px;line-height:1.2;color:var(--grey)}
${S} .day.on .dot{background:var(--gold);border-color:var(--gold)}
${S} .day.on .dl{color:var(--paper);font-weight:700}
${S} .days.in .day.on .dot{animation:why-fill .7s ${EASE} both;animation-delay:calc(.55s + var(--i) * .38s)}
${S} .days.in .day.on .dl{animation:why-lab .5s ease both;animation-delay:calc(.6s + var(--i) * .38s)}
${S} .days.in .day.off .dot{animation:why-pulse .7s ease-in-out both;animation-delay:calc(1.45s + (var(--i) - 2) * .16s)}
@keyframes why-fill{0%{background:transparent;border-color:var(--grey);transform:scale(.86)}55%{background:var(--gold);border-color:var(--gold);transform:scale(1.08)}100%{background:var(--gold);border-color:var(--gold);transform:none}}
@keyframes why-lab{from{color:var(--grey)}to{color:var(--paper)}}
@keyframes why-pulse{0%{transform:none;border-color:var(--grey)}45%{transform:scale(1.14);border-color:var(--paper)}100%{transform:none;border-color:var(--grey)}}`
    });
  })();

  /* ───────────────────────── 3  Our solution ───────────────────────── */
  (function () {
    var id = 'solution', S = sel(id);
    var cells = [
      ['LuSchool', 'In the <span class="accent">madrasa or maktab</span>, the teacher takes the register and marks the exact words a pupil misreads.'],
      ['LuVideo', '<span class="accent">Online</span>, teacher and pupil read the same Quran page on a call.'],
      ['LuHouse', 'At <span class="accent">home</span>, the pupil practises those words and the parent gets the teacher’s update.'],
      ['LuLayers', '<span class="accent">One pupil record</span> that moves with the child to any teacher.']
    ];
    var grid = cells.map(function (c, i) {
      var x = 96 + (i % 2) * 472, y = 336 + Math.floor(i / 2) * 184;
      return '<div class="cell" data-build="' + (3 + i) + '" style="left:' + x + 'px;top:' + y + 'px">' + ico(c[0]) + '<div class="tx">' + c[1] + '</div></div>';
    }).join('\n');
    SLIDES.push({
      n: 3, id: id, theme: 'black', title: 'Our solution',
      html: `
<div class="head" data-build="1">Ta’allam carries the teacher’s corrections home.</div>
<div class="ph ph-a" data-build="2"><div class="ph-in"><img class="phone" src="img/cut-student-quran-homework.png" alt="Pupil phone: a Quran page with the words the teacher marked"></div></div>
<div class="ph ph-b" data-build="2"><div class="ph-in"><img class="phone" src="img/cut-parent-home.png" alt="Parent phone: the last six lessons and the teacher’s latest update"></div></div>
${grid}
<div class="who" data-build="7">For <span class="accent">madrasas, maktabs and mosques</span>. <span class="accent">Individual teachers</span> can join too.</div>`,
      css: common(id) + `
${S} .head{position:absolute;left:96px;top:168px;width:860px;font-family:var(--font);font-size:50px;font-weight:700;line-height:1.3;color:var(--paper)}
${S} .cell{position:absolute;width:432px;height:160px;display:flex;align-items:center;gap:38px;color:var(--paper)}
${S} .cell .ico{font-size:67px;width:67px;height:67px}
${S} .cell .tx{font-family:var(--font);font-size:24px;line-height:1.32}
${S} .who{position:absolute;left:96px;top:728px;width:944px;height:80px;line-height:80px;font-family:var(--font);font-size:26px;color:var(--paper);white-space:nowrap}
${S} .ph{position:absolute;top:200px;width:299.5px;height:624px}
${S} .ph-a{left:1022px;z-index:1}
${S} .ph-b{left:1286px;z-index:2}
${S} .ph-in{width:100%;height:100%;transform-origin:50% 100%}
${S} .ph-a .ph-in{transform:rotate(-1.5deg)}
${S} .ph-b .ph-in{transform:rotate(1.5deg)}
${S} .ph img{display:block;width:100%;height:100%}
${S} .ph-a.in .ph-in{animation:solution-up-a 1.25s ${EASE} both}
${S} .ph-b.in .ph-in{animation:solution-up-b 1.25s ${EASE} .16s both}
@keyframes solution-up-a{from{opacity:0;transform:translateY(190px) rotate(-7deg)}to{opacity:1;transform:rotate(-1.5deg)}}
@keyframes solution-up-b{from{opacity:0;transform:translateY(190px) rotate(7deg)}to{opacity:1;transform:rotate(1.5deg)}}`
    });
  })();

  /* ───────────────────────── 4  Market research and market ───────────────────────── */
  (function () {
    var id = 'market', S = sel(id);
    var learned = [
      ['LuMessageSquareText', 'An online Quran academy teaches through “<span class="accent">calls, chats and recordings, all in different apps</span>”.'],
      ['LuNotebookPen', 'Notes kept in a <span class="accent">paper book</span> are hard for a parent to act on at home.'],
      ['LuLandmark', 'The <span class="accent">committee decides the budget</span>, so the school is the customer, not the family.'],
      ['LuUsers', 'It should be <span class="accent">designed with the learners</span> who will use it.']
    ];
    var who = [
      ['LuSchool', 'Madrasas'],
      ['LuVideo', 'Online Quran academies'],
      ['LuCalendarDays', 'Weekend maktabs'],
      ['LuUserRound', 'Individual teachers']
    ];
    function rows(list, bold) {
      return list.map(function (r, i) {
        var d = (0.18 + i * 0.13).toFixed(2);
        return '<div class="row" style="top:' + (56 + i * 137.6) + 'px;--d:' + d + 's">' + ico(r[0]) +
          '<div class="tx">' + (bold ? '<span class="accent">' + r[1] + '</span>' : r[1]) + '</div></div>';
      }).join('\n');
    }
    SLIDES.push({
      n: 4, id: id, theme: 'white', title: 'Market research and market',
      html: `
<div class="col col-a" data-build="1">
<div class="label">What we learned · 4 conversations</div>
${rows(learned, false)}
</div>
<div class="col col-b" data-build="2">
<div class="divider" aria-hidden="true"></div>
<div class="label">Who it is for</div>
${rows(who, true)}
</div>`,
      css: common(id) + `
${S} .col{position:absolute;top:184px;height:620px}
${S} .col-a{left:96px;width:700px}
${S} .col-b{left:864px;width:660px}
${S} .label{position:absolute;left:0;top:0;height:45px;display:flex;align-items:center;white-space:nowrap;font-family:var(--font);font-size:21.5px;font-weight:700;letter-spacing:.3em;text-transform:uppercase;color:var(--rust)}
${S} .row{position:absolute;left:0;height:128px;display:flex;align-items:center;gap:38px;color:var(--ink)}
${S} .col-a .row{width:696px}
${S} .col-b .row{width:640px}
${S} .row .ico{font-size:67px;width:67px;height:67px}
${S} .row .tx{font-family:var(--font);font-size:26px;line-height:1.36}
${S} .col-b .row .tx{font-size:30px}
${S} .divider{position:absolute;left:-40px;top:8px;width:2px;height:600px;background:var(--line);transform-origin:50% 0}
${S} .col.in .row{animation:market-row .8s ${EASE} both;animation-delay:var(--d)}
${S} .col.in .label{animation:market-fade .6s ease both}
${S} .col-b.in .divider{animation:market-div 1.1s ${EASE} both}
@keyframes market-row{from{opacity:0;transform:translateX(-28px)}to{opacity:1;transform:none}}
@keyframes market-div{from{transform:scaleY(0)}to{transform:none}}`
    });
  })();

  /* ───────────────────────── 5  Our USP ───────────────────────── */
  (function () {
    var id = 'usp', S = sel(id);
    var cols = ['In the madrasa', 'Live online lesson', 'Practice at home'];
    var heads = cols.map(function (c, i) {
      return '<div class="colh" data-build="2" style="left:' + (696 + i * 280) + 'px">' + c + '</div>';
    }).join('');
    var ring = '<svg viewBox="0 0 64 64" aria-hidden="true"><circle cx="32" cy="32" r="30.5" fill="none" stroke-width="3" stroke-dasharray="14 9.95"></circle></svg>';
    function marks(m) {
      return m.map(function (on, i) {
        return '<span class="mk ' + (on ? 'on' : 'off') + '" style="left:' + (792 + i * 280) + 'px;--i:' + i + '">' + (on ? '' : ring) + '</span>';
      }).join('');
    }
    function name(n, d) { return '<div class="nm"><div class="n">' + n + '</div><div class="d">' + d + '</div></div>'; }
    SLIDES.push({
      n: 5, id: id, theme: 'black', title: 'Our USP',
      html: `
<div class="head" data-build="1">One record, from the madrasa, to the online lesson, to home.</div>
${heads}
<div class="row" data-build="3" style="top:364.8px">${name('Qutor', 'Tutor marketplace with an online classroom')}${marks([0, 1, 0])}</div>
<div class="row" data-build="4" style="top:508.8px">${name('IlmFlow', 'Registers, progress, fees and parent updates')}${marks([1, 0, 0])}</div>
<div class="row us" data-build="5" style="top:652.8px"><div class="band" aria-hidden="true"></div><div class="link" aria-hidden="true"></div>${name('Ta’allam', 'The madrasa lesson, the online lesson and home')}${marks([1, 1, 1])}</div>`,
      css: common(id) + `
${S} .head{position:absolute;left:96px;top:146px;width:1280px;font-family:var(--font);font-size:46px;font-weight:700;line-height:1.28;color:var(--paper)}
${S} .colh{position:absolute;top:291px;width:256px;height:54px;display:flex;align-items:center;justify-content:center;white-space:nowrap;font-family:var(--font);font-size:25px;font-weight:700;color:var(--grey)}
${S} .row{position:absolute;left:0;width:1600px;height:118.4px}
${S} .nm{position:absolute;left:112px;top:0;width:560px;height:118.4px;display:flex;flex-direction:column;justify-content:center;font-family:var(--font)}
${S} .n{font-size:34px;font-weight:700;line-height:1.2;color:var(--paper)}
${S} .d{font-size:23px;line-height:1.3;letter-spacing:.02em;color:var(--grey)}
${S} .us .n{font-size:40px;color:var(--ink)}
${S} .us .d{color:var(--soft)}
${S} .mk{position:absolute;top:27.2px;width:64px;height:64px;border-radius:50%;box-sizing:border-box}
${S} .mk svg{display:block;width:64px;height:64px;stroke:var(--soft)}
${S} .mk.on{background:var(--gold)}
${S} .us .mk.on{background:var(--rust)}
${S} .mk.on::after{content:"";position:absolute;inset:0;border-radius:50%;border:3px solid var(--gold);opacity:0}
${S} .us .mk.on::after{border-color:var(--rust)}
${S} .band{position:absolute;left:72px;top:-9.6px;width:1456px;height:137.6px;border-radius:19px;background:var(--paper)}
${S} .link{position:absolute;left:824px;top:57.7px;width:560px;height:3px;background:var(--rust);opacity:0;transform-origin:0 50%}

${S} .row.in .mk.off svg{animation:usp-ring .9s ${EASE} both;animation-delay:calc(.15s + var(--i) * .1s)}
${S} .row.in .mk.on{animation:usp-pop .7s ${EASE} both;animation-delay:calc(.45s + var(--i) * .1s)}
${S} .row.in .mk.on::after{animation:usp-ripple 1s ease-out both;animation-delay:calc(.6s + var(--i) * .1s)}
@keyframes usp-ring{from{opacity:0;transform:rotate(-70deg) scale(.7)}to{opacity:1;transform:none}}
@keyframes usp-pop{0%{opacity:0;transform:scale(.2)}60%{opacity:1;transform:scale(1.1)}100%{opacity:1;transform:none}}
@keyframes usp-ripple{0%{opacity:.75;transform:scale(1)}100%{opacity:0;transform:scale(2.1)}}

${S} .us.in .band{animation:usp-sweep 1s ${EASE} both}
@keyframes usp-sweep{from{clip-path:inset(0 100% 0 0 round 19px)}to{clip-path:inset(0 0 0 0 round 19px)}}
${S} .us.in .nm{animation:usp-name .7s ${EASE} .3s both}
@keyframes usp-name{from{opacity:0;transform:translateX(-24px)}to{opacity:1;transform:none}}
${S} .us.in .mk.on{animation:usp-pop .7s ${EASE} both;animation-delay:calc(.95s + var(--i) * .34s)}
${S} .us.in .mk.on::after{animation:usp-ripple 1.1s ease-out both;animation-delay:calc(1.12s + var(--i) * .34s)}
${S} .us.in .link{animation:usp-link 2.3s ${EASE} 1.05s both}
@keyframes usp-link{0%{opacity:1;transform:scaleX(0)}40%{opacity:1;transform:scaleX(1)}65%{opacity:1;transform:scaleX(1)}100%{opacity:0;transform:scaleX(1)}}`
    });
  })();

  /* ───────────────────────── 6  Commercial model ───────────────────────── */
  (function () {
    var id = 'plans', S = sel(id);
    function count(n) { return '<span class="count" data-count-to="' + n + '" data-prefix="£">£' + n + '</span>'; }
    var plans = [
      ['Madrasa Starter', count(69), ['5 teachers', '150 pupils', '375 live hours'], '46p a pupil when full', false],
      ['Madrasa Pro', count(179), ['15 teachers', '450 pupils', '1,125 live hours'], 'About 40p a pupil when full', true],
      ['Madrasa Enterprise', 'from ' + count(349), ['30 teachers', '900 pupils', '2,250 live hours'], 'About 39p a pupil when full', false]
    ];
    var cards = plans.map(function (p, i) {
      return '<div class="card' + (p[4] ? ' dark' : '') + '" data-build="' + (2 + i) + '" data-fx="up" style="left:' + (96 + i * 476.8) + 'px">' +
        '<div class="pn">' + p[0] + '</div>' +
        '<div class="pp"><span class="pv">' + p[1] + '</span><span class="pm">a month</span></div>' +
        '<div class="pi">' + p[2].map(function (t, j) { return '<div style="--j:' + j + '">' + t + '</div>'; }).join('') + '</div>' +
        '<div class="pill">' + p[3] + '</div></div>';
    }).join('\n');
    var solo = [['FREE', '£0', '5 pupils · 7.5 hours'], ['GO', '£4.99', '10 pupils · 28 hours'], ['PLUS', '£14.99', '30 pupils · 90 hours']];
    var solos = solo.map(function (s, i) {
      return '<div class="solo" style="left:' + (504 + i * 304) + 'px;--i:' + i + '"><div class="sn">' + s[0] + '</div><div class="sp">' + s[1] + '</div><div class="sd">' + s[2] + '</div></div>';
    }).join('');
    SLIDES.push({
      n: 6, id: id, theme: 'white', title: 'Commercial model',
      html: `
<div class="inc" data-build="1">Every plan includes the <span class="accent">register, the shared Quran page, home practice and parent updates</span>.</div>
${cards}
<div class="tband" data-build="5">
${ico('LuUserRound')}
<div class="th"><div class="t1">Individual teachers</div><div class="t2">One teacher, their own pupils</div></div>
${solos}
</div>`,
      css: common(id) + `
${S} .inc{position:absolute;left:96px;top:163px;width:1312px;height:64px;line-height:64px;white-space:nowrap;font-family:var(--font);font-size:28px;color:var(--ink)}
${S} .card{position:absolute;top:252.8px;width:454.4px;height:384px;box-sizing:border-box;border-radius:19px;border:2.5px solid var(--line);background:var(--paper);color:var(--ink);font-family:var(--font)}
${S} .card.dark{background:var(--ink);border-color:var(--ink);color:var(--paper)}
${S} .pn{position:absolute;left:33px;top:23px;height:48px;line-height:48px;font-size:26px;font-weight:700;color:var(--rust);white-space:nowrap}
${S} .card.dark .pn{color:var(--gold)}
${S} .pp{position:absolute;left:33px;top:71px;height:88px;display:flex;align-items:baseline;white-space:nowrap;line-height:88px}
${S} .pv{font-size:56px;font-weight:700;font-variant-numeric:tabular-nums}
${S} .pm{margin-left:14px;font-size:23px;letter-spacing:.02em;color:var(--soft)}
${S} .card.dark .pm{color:var(--grey)}
${S} .pi{position:absolute;left:33px;top:164px;font-size:27px;line-height:40px;white-space:nowrap}
${S} .pill{position:absolute;left:26.3px;top:301.5px;width:396.8px;height:57.6px;border-radius:16px;background:var(--panel);color:var(--ink);display:flex;align-items:center;justify-content:center;font-size:24px;font-weight:700;white-space:nowrap}
${S} .card.dark .pill{background:var(--gold)}
${S} .card.in .pn{animation:plans-fade .6s ease .15s both}
${S} .card.in .pp{animation:plans-rise .7s ${EASE} .22s both}
${S} .card.in .pi > div{animation:plans-rise .6s ${EASE} both;animation-delay:calc(.36s + var(--j) * .09s)}
${S} .card.in .pill{animation:plans-pill .8s ${EASE} .7s both}
@keyframes plans-pill{from{opacity:0;transform:translateY(14px) scale(.96)}to{opacity:1;transform:none}}

${S} .tband{position:absolute;left:96px;top:662.4px;width:1408px;height:156.8px;border-radius:19px;background:var(--panel);color:var(--ink);font-family:var(--font)}
${S} .tband .ico{position:absolute;left:35px;top:42px;font-size:72px;width:72px;height:72px}
${S} .th{position:absolute;left:131px;top:0;height:156.8px;display:flex;flex-direction:column;justify-content:center;white-space:nowrap}
${S} .t1{font-size:28px;font-weight:700;line-height:1.25}
${S} .t2{font-size:23px;line-height:1.25;letter-spacing:.02em;color:var(--soft)}
${S} .solo{position:absolute;top:0;width:288px;height:156.8px;display:flex;flex-direction:column;justify-content:center;white-space:nowrap}
${S} .sn{font-size:20px;font-weight:700;letter-spacing:.2em;line-height:1.25}
${S} .sp{font-size:34px;font-weight:700;line-height:1.2;color:var(--rust)}
${S} .sd{font-size:22px;line-height:1.3}
${S} .tband.in .th{animation:plans-fade .6s ease .15s both}
${S} .tband.in .solo{animation:plans-rise .7s ${EASE} both;animation-delay:calc(.3s + var(--i) * .14s)}`
    });
  })();
})();
