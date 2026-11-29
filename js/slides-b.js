// Ta’allam deck, slides 7 to 11 (SLIDES-B). Text is copied from ref/build8.js; do not reword.
(function () {
  var I = window.ICONS || {};
  var EASE = 'cubic-bezier(.2,.8,.2,1)';
  var list = (window.TAALLAM_SLIDES = window.TAALLAM_SLIDES || []);

  // Scope helper: every selector starts with .slide[data-id="<id>"]
  function scope(id, css) {
    return css.replace(/§/g, '.slide[data-id="' + id + '"]').replace(/¤/g, id).replace(/EASE/g, EASE);
  }

  // Shrinks a single-line text until it fits its box, so the deck's line breaks hold
  // whether Calibri is installed or the fallback font (which is wider) is used.
  function fit(el, sel, tries) {
    if (!el || !el.querySelectorAll) return;
    [].forEach.call(el.querySelectorAll(sel), function (n) {
      n.style.fontSize = '';
      n.style.whiteSpace = '';
      if (!n.clientWidth) { // not laid out yet: leave it wrapping and look again shortly
        if ((tries || 0) < 20) setTimeout(function () { fit(el, sel, (tries || 0) + 1); }, 50);
        return;
      }
      n.style.whiteSpace = 'nowrap';
      var fs = parseFloat(getComputedStyle(n).fontSize) || 0, min = fs * 0.68;
      while (fs > min && n.scrollWidth > n.clientWidth + 1) { fs -= 1; n.style.fontSize = fs + 'px'; }
    });
  }

  // Shared pieces, emitted once per slide under that slide's own scope and keyframe prefix.
  function base(id, accentVar) {
    return scope(id, `
§ .abs{position:absolute;margin:0}
§ p{margin:0}
§ .accent{color:var(${accentVar});font-weight:700}
§ .ico{display:flex;flex:none;line-height:1}
§ .ico svg{display:block;stroke-width:1.5;overflow:visible}
§ .lbl{font-size:24px;font-weight:700;letter-spacing:.28em;text-transform:uppercase;line-height:1.2;white-space:nowrap}
@keyframes ¤-draw{from{stroke-dasharray:90;stroke-dashoffset:90}to{stroke-dasharray:90;stroke-dashoffset:0}}
@keyframes ¤-fade{from{opacity:0}}
@keyframes ¤-rise{from{opacity:0;transform:translateY(22px)}}
@keyframes ¤-fromleft{from{opacity:0;transform:translateX(-46px)}}
§ .in .ico svg *, § .in.ico svg *{animation:¤-draw 1.1s cubic-bezier(.5,0,.2,1) .12s backwards}
@media (prefers-reduced-motion: reduce){
  § *, § *::before, § *::after{animation:none !important}
}
`);
  }

  /* ───────────────────────── 7  How we make money ───────────────────────── */
  list.push({
    n: 7,
    id: 'money',
    theme: 'black',
    title: 'How we make money',
    html: `
<div class="abs row" style="top:240px" data-build="1" data-fx="left">
  <span class="ico">${I.LuRepeat}</span>
  <p>Madrasas and teachers pay a <span class="accent">monthly subscription</span>. Families pay us nothing.</p>
</div>
<div class="abs row" style="top:416px" data-build="2" data-fx="left">
  <span class="ico">${I.LuServer}</span>
  <p>Hosting for live lessons is budgeted at <span class="accent">£100 a month</span> for all schools together.</p>
</div>
<div class="abs row" style="top:592px" data-build="3" data-fx="left">
  <span class="ico">${I.LuTarget}</span>
  <p>Staff and support costs come next. <span class="accent">The pilot will give us those numbers.</span></p>
</div>
<div class="abs card-wrap" data-build="4">
  <div class="card">
    <div class="lbl be-label">BREAK-EVEN ON HOSTING</div>
    <div class="be-fig"><span class="count" data-build="4" data-count-to="2">2</span></div>
    <div class="be-text"><strong>Starter madrasas</strong><span>or one Pro madrasa</span></div>
  </div>
</div>`,
    css: base('money', '--gold') + scope('money', `
§ .row{left:96px;width:848px;height:134px;display:flex;align-items:center;gap:38px;color:var(--paper)}
§ .row .ico{font-size:74px}
§ .row p{font-size:30px;line-height:1.2;width:736px}
§ .row.in .ico{animation:¤-icon .9s EASE .1s backwards}
§ .row.in .accent{animation:¤-glow 1.4s ease .45s backwards}
@keyframes ¤-icon{from{opacity:0;transform:scale(.55) rotate(-25deg)}}
@keyframes ¤-glow{from{color:var(--paper)}}

§ .card-wrap{left:1016px;top:208px;width:488px;height:568px;perspective:1600px}
§ .card{position:absolute;inset:0;border-radius:22px;background:var(--paper);color:var(--ink);
  box-shadow:0 40px 90px rgba(0,0,0,.55);transform-origin:50% 100%;backface-visibility:hidden}
§ .be-label{position:absolute;left:0;right:0;top:32px;height:48px;display:flex;align-items:center;justify-content:center;
  color:var(--rust);padding-left:.28em}
§ .be-fig{position:absolute;left:0;right:0;top:88px;height:240px;display:flex;align-items:center;justify-content:center;
  font-size:244px;font-weight:700;line-height:1;color:var(--ink);font-variant-numeric:tabular-nums}
§ .be-fig .count{display:inline-block}
§ .be-text{position:absolute;left:0;right:0;top:336px;height:144px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center}
§ .be-text strong{font-size:40px;font-weight:700;line-height:1.2;color:var(--ink)}
§ .be-text span{font-size:31px;line-height:1.2;color:var(--soft)}

§ .card-wrap.in .card{animation:¤-flip 1.1s EASE backwards}
§ .card-wrap.in .be-label{animation:¤-fade .7s ease .45s backwards}
§ .card-wrap.in .be-fig{animation:¤-fig 1s EASE .55s backwards}
§ .card-wrap.in .be-text strong{animation:¤-rise .7s EASE 1s backwards}
§ .card-wrap.in .be-text span{animation:¤-rise .7s EASE 1.15s backwards}
@keyframes ¤-flip{from{opacity:0;transform:translateY(90px) rotateX(-62deg) scale(.94)}}
@keyframes ¤-fig{from{opacity:0;transform:scale(.6)}}
`),
  });

  /* ───────────────────────── 8  Partnerships and growth ───────────────────────── */
  function partner(i, icon, html) {
    return `
<div class="abs row" style="top:${240 + i * 144}px;--d:${(0.15 + i * 0.14).toFixed(2)}s" data-build="1">
  <div class="row-in"><span class="ico">${icon}</span><p>${html}</p></div>
</div>`;
  }
  function step(i, text) {
    var last = i === 4;
    return `
<div class="abs step${last ? ' last' : ''}" style="top:${237 + i * 88}px" data-build="${3 + i}">
  <span class="dot"></span><p>${text}</p>
</div>`;
  }
  list.push({
    n: 8,
    id: 'growth',
    theme: 'white',
    title: 'Partnerships and growth',
    html: `
<div class="abs lbl" style="left:96px;top:184px" data-build="1">PARTNERSHIPS WE WANT</div>
${partner(0, I.LuHandshake, '<span class="accent">Mosque maktabs</span>: introductions to three to five that would try it with a class.')}
${partner(1, I.LuGraduationCap, '<span class="accent">Institutions</span>: a curriculum lead to review our practice tasks.')}
${partner(2, I.LuLandmark, '<span class="accent">Large mosques</span>: their teachers’ view on whether catch-up practice fits the timetable.')}
<div class="abs divider" data-build="2"><i></i></div>
<div class="abs lbl" style="left:864px;top:184px" data-build="2">GROWTH · WHAT WE WANT</div>
<div class="abs gline" data-build="2"><i></i></div>
${step(0, 'Maktabs and madrasas start on the <span class="nb">90-day</span> trial')}
${step(1, 'Our first paying madrasas')}
${step(2, 'Hosting paid for by subscriptions')}
${step(3, 'Individual teachers signing up')}
${step(4, '50 madrasas, maktabs and academies')}
<div class="abs ask" data-build="8">
  <div class="bar"></div>
  <div class="txt"><p><span class="a1">Try Ta’allam for 90 days. </span><span class="a2">We will show you what reaches home.</span></p></div>
</div>`,
    onEnter: function (el) { fit(el, '.ask p'); },
    css: base('growth', '--rust') + scope('growth', `
§ .lbl{color:var(--rust)}
§ .row{left:96px;width:696px;height:131px;color:var(--ink)}
§ .row-in{display:flex;align-items:center;gap:38px;height:100%}
§ .row .ico{font-size:67px}
§ .row p{font-size:29px;line-height:1.26;width:590px}
§ .row.in .row-in{animation:¤-fromleft .8s EASE var(--d,0s) backwards}
§ .row.in .ico svg *{animation-delay:calc(var(--d,0s) + .1s)}

§ .divider{left:824px;top:192px;width:1px;height:472px}
§ .divider i{display:block;width:100%;height:100%;background:var(--line);transform-origin:50% 0}
§ .divider.in i{animation:¤-down 1s cubic-bezier(.6,0,.2,1) backwards}
§ .gline{left:881px;top:277px;width:3px;height:352px}
§ .gline i{display:block;width:100%;height:100%;background:var(--line);transform-origin:50% 0;border-radius:2px}
§ .gline.in i{animation:¤-down 1.5s cubic-bezier(.6,0,.2,1) .25s backwards}
@keyframes ¤-down{from{transform:scaleY(0)}}

§ .step{left:864px;width:640px;height:80px;display:flex;align-items:center;color:var(--ink)}
§ .step .dot{position:relative;flex:none;width:35px;height:35px;border-radius:50%;background:var(--ink);margin-right:37px}
§ .step p{font-size:30px;line-height:1.2;width:568px}
§ .step .nb{white-space:nowrap}
§ .step.last .dot{background:var(--rust)}
§ .step.last p{font-weight:700}
§ .step.in .dot{animation:¤-pop .6s cubic-bezier(.3,1.5,.5,1) backwards}
§ .step.in p{animation:¤-fromleft .7s EASE .08s backwards}
§ .step.last .dot::after{content:"";position:absolute;inset:0;border-radius:50%;border:3px solid var(--rust);opacity:0}
§ .step.last.in .dot{animation:¤-land .9s cubic-bezier(.3,1.4,.5,1) backwards}
§ .step.last.in .dot::after{animation:¤-ring 1.5s ease-out .3s 2 backwards}
§ .step.last.in p{animation:¤-fromleft .8s EASE .15s backwards}
@keyframes ¤-pop{from{transform:scale(0)}}
@keyframes ¤-land{from{transform:scale(0)}55%{transform:scale(1.35)}}
@keyframes ¤-ring{from{opacity:.8;transform:scale(1)}to{opacity:0;transform:scale(2.6)}}

§ .ask{left:96px;top:688px;width:1408px;height:138px}
§ .ask .bar{position:absolute;inset:0;border-radius:19px;background:var(--ink)}
§ .ask .txt{position:absolute;left:48px;right:48px;top:0;bottom:0;display:flex;align-items:center}
§ .ask p{width:100%;font-size:47px;font-weight:700;line-height:1.15;color:var(--paper)}
§ .ask .a2{color:var(--gold)}
§ .ask.in .bar{animation:¤-sweep 1s cubic-bezier(.7,0,.2,1) backwards}
§ .ask.in .a1{animation:¤-fade .6s ease .55s backwards}
§ .ask.in .a2{animation:¤-fade .8s ease .95s backwards}
@keyframes ¤-sweep{from{clip-path:inset(0 100% 0 0 round 19px)}to{clip-path:inset(0 0 0 0 round 19px)}}
`),
  });

  /* ───────────────────────── 9  Live demonstration ───────────────────────── */
  function demo(i, icon, html) {
    return `
<div class="abs row" style="top:${[296, 405, 514, 622][i]}px" data-build="${3 + i}" data-fx="left">
  <span class="ico">${icon}</span><p>${html}</p>
</div>`;
  }
  list.push({
    n: 9,
    id: 'demo',
    theme: 'black',
    title: 'Live demonstration',
    html: `
<div class="abs head" data-build="1"><p><span>You</span> <span>are</span> <span>the</span> <span>teacher.</span></p></div>
<div class="abs shot" data-build="2" data-fx="scale">
  <img src="img/teacher-register.png" alt="The teacher’s register with Ahmed’s attendance">
</div>
<div class="abs phone-wrap" data-build="2">
  <div class="phone-rise"><img class="phone" src="img/cut-parent-home.png" alt="Parent phone with the teacher’s update"></div>
</div>
${demo(0, I.LuClipboardCheck, '<span class="accent">Take the register</span> and fix a mistake.')}
${demo(1, I.LuPencilLine, '<span class="accent">Mark the word</span> a pupil misread.')}
${demo(2, I.LuSend, '<span class="accent">Approve the update</span> to the parent.')}
${demo(3, I.LuSmartphone, '<span class="accent">See it arrive</span> on the parent’s phone.')}
<div class="abs close" data-build="7"><span class="c1">We are not replacing the mosque. </span><span class="accent c2">We are extending its reach.</span></div>`,
    onEnter: function (el) { fit(el, '.head p'); },
    css: base('demo', '--gold') + scope('demo', `
§ .head{left:96px;top:168px;width:540px;height:96px;display:flex;align-items:center}
§ .head p{width:100%;font-size:67px;font-weight:700;line-height:1.1;color:var(--paper)}
§ .head span{display:inline-block}
§ .head.in span{animation:¤-word .8s EASE backwards}
§ .head.in span:nth-child(2){animation-delay:.09s}
§ .head.in span:nth-child(3){animation-delay:.18s}
§ .head.in span:nth-child(4){animation-delay:.27s}
@keyframes ¤-word{from{opacity:0;transform:translateY(44px)}}

§ .row{left:96px;width:528px;height:96px;display:flex;align-items:center;gap:38px;color:var(--paper)}
§ .row .ico{font-size:64px}
§ .row p{font-size:31px;line-height:1.24;width:426px}
§ .row.in .ico{animation:¤-icon .8s EASE .08s backwards}
@keyframes ¤-icon{from{opacity:0;transform:scale(.5)}}

§ .shot{left:656px;top:240px;width:520px;height:411px}
§ .shot img{display:block;width:100%;height:100%;border-radius:14px;
  box-shadow:0 0 0 1px rgba(255,255,255,.10),0 34px 80px rgba(0,0,0,.6)}
§ .shot.in img{animation:¤-shot 1.1s EASE backwards}
@keyframes ¤-shot{from{transform:scale(.86) translateY(30px);filter:blur(8px)}}

§ .phone-wrap{left:1216px;top:192px;width:300px;height:624px}
§ .phone-rise{width:100%;height:100%}
§ .phone-wrap img{display:block;width:100%;height:100%}
§ .phone-wrap.in .phone-rise{animation:¤-phone 1.2s EASE .28s backwards}
@keyframes ¤-phone{from{opacity:0;transform:translateY(190px) rotate(3deg)}}

§ .close{left:96px;top:736px;width:1088px;height:80px;display:flex;align-items:center;flex-wrap:wrap;
  font-size:38px;line-height:1.2;color:var(--paper)}
§ .close span{white-space:pre-wrap}
§ .close.in .c1{animation:¤-fade .7s ease backwards}
§ .close.in .c2{animation:¤-fade .9s ease .55s backwards}
`),
  });

  /* ───────────────────────── 10  Ta’allam, all together ───────────────────────── */
  var FROM = ['-70px,-50px', '0px,-80px', '70px,-50px', '-70px,50px', '0px,80px', '90px,60px'];
  function tilePos(i) {
    return 'left:' + (96 + (i % 3) * 477) + 'px;top:' + (200 + Math.floor(i / 3) * 304) + 'px';
  }
  function tile(i, icon, html) {
    return `
<div class="abs tile-wrap" style="${tilePos(i)};--from:${FROM[i]}" data-build="${i + 1}">
  <div class="tile"><span class="ico">${icon}</span><p>${html}</p></div>
</div>`;
  }
  list.push({
    n: 10,
    id: 'together',
    theme: 'white',
    title: 'Ta’allam',
    html: `
${tile(0, I.LuSchool, 'For <span class="accent">madrasas, maktabs and mosques</span>')}
${tile(1, I.LuUserRound, 'And <span class="accent">individual teachers</span>, free to start')}
${tile(2, I.LuLayers, '<span class="accent">One pupil record</span> from madrasa to home')}
${tile(3, I.LuShieldCheck, '<span class="accent">The teacher approves</span> every update')}
${tile(4, I.LuWallet, 'From <span class="accent">46p a pupil</span> a month')}
<div class="abs tile-wrap ask" style="${tilePos(5)};--from:${FROM[5]}" data-build="6">
  <div class="tile"><div class="ask-text"><strong>Try Ta’allam for 90 days.</strong><span>We will show you what reaches home.</span></div></div>
</div>`,
    onEnter: function (el) { fit(el, '.ask-text strong'); },
    css: base('together', '--rust') + scope('together', `
§ .tile-wrap{width:454px;height:278px}
§ .tile{position:absolute;inset:0;border-radius:19px;background:var(--panel);color:var(--ink)}
§ .tile .ico{position:absolute;left:38px;top:38px;font-size:74px}
§ .tile p{position:absolute;left:38px;top:131px;width:392px;font-size:34px;line-height:1.2}
§ .tile-wrap.in .tile{animation:¤-tile 1s EASE backwards}
§ .tile-wrap.in .ico{animation:¤-fade .5s ease .2s backwards}
§ .tile-wrap.in .ico svg *{animation-delay:.3s}
§ .tile-wrap.in p{animation:¤-rise .7s EASE .3s backwards}
@keyframes ¤-tile{from{opacity:0;transform:translate(var(--from)) scale(.86)}}

§ .ask .tile{background:var(--ink);color:var(--paper);box-shadow:0 0 0 0 var(--gold)}
§ .ask-text{position:absolute;left:38px;top:0;bottom:0;width:392px;display:flex;flex-direction:column;justify-content:center}
§ .ask-text strong{display:block;width:100%;font-size:38px;font-weight:700;line-height:1.2;color:var(--paper)}
§ .ask-text span{font-size:30px;font-weight:700;line-height:1.2;color:var(--gold)}
§ .ask.in .tile{animation:¤-asktile 1.2s EASE backwards, ¤-halo 1.6s ease-out .9s backwards}
§ .ask.in strong{animation:¤-rise .7s EASE .55s backwards}
§ .ask.in .ask-text span{animation:¤-rise .8s EASE .85s backwards}
@keyframes ¤-asktile{from{opacity:0;transform:translate(var(--from)) scale(.7)}60%{transform:translate(0,0) scale(1.035)}}
@keyframes ¤-halo{from{box-shadow:0 0 0 0 var(--gold)}60%{box-shadow:0 0 0 10px var(--gold)}to{box-shadow:0 0 0 22px transparent}}
`),
  });

  /* ───────────────────────── 11  Closing hadith ───────────────────────── */
  function words(line, start) {
    return line.split(' ').map(function (w, i) {
      return '<span class="w" style="--i:' + (start + i) + '">' + w + '</span>';
    }).join(' ');
  }
  list.push({
    n: 11,
    id: 'close',
    theme: 'black',
    title: '',
    html: `
<div class="logo-hero" style="left:728px;top:96px;width:144px;height:144px"><img src="img/logo.png" alt="Ta’allam logo"></div>
<div class="abs quote" data-build="1"><p><span class="ln">${words('“The best among you are those who', 0)}</span> <span class="ln">${words('learn the Qur’an and teach it.”', 7)}</span></p></div>
<div class="abs rule" data-build="2"><i></i></div>
<div class="abs source" data-build="2"><span class="who">The Prophet Muhammad, peace be upon him</span><span class="ref">Sahih al-Bukhari 5027</span></div>
<div class="abs thanks" data-build="3"><span>Thank you. JazakAllahu khayran.</span></div>`,
    onEnter: function (el) { fit(el, '.quote p'); },
    css: base('close', '--gold') + scope('close', `
§ .quote{left:160px;top:280px;width:1280px;height:272px;display:flex;align-items:center;justify-content:center;
  text-align:center;color:var(--paper)}
§ .quote p{width:100%;font-size:75px;font-weight:700;line-height:1.2}
§ .quote .ln{display:block}
§ .quote .w{display:inline-block}
§ .quote.in .w{animation:¤-fade 1.5s ease calc(.2s + var(--i) * .16s) backwards}

§ .rule{left:736px;top:578px;width:128px;height:3px}
§ .rule i{display:block;width:100%;height:100%;background:var(--paper);transform-origin:50% 50%}
§ .rule.in i{animation:¤-rule 1.2s cubic-bezier(.6,0,.2,1) 1.9s backwards}
@keyframes ¤-rule{from{transform:scaleX(0)}}

§ .source{left:160px;top:600px;width:1280px;height:112px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center}
§ .source .who{font-size:33px;line-height:1.2;color:var(--paper)}
§ .source .ref{font-size:27px;line-height:1.2;color:var(--grey)}
§ .source.in .who{animation:¤-fade 1.2s ease 2.3s backwards}
§ .source.in .ref{animation:¤-fade 1.2s ease 2.6s backwards}

§ .thanks{left:160px;top:752px;width:1280px;height:64px;display:flex;align-items:center;justify-content:center;
  font-size:31px;line-height:1.2;color:var(--grey)}
§ .thanks.in span{animation:¤-fade 1.4s ease 2.9s backwards}
`),
  });
})();
