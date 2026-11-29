/* Phone screens: the Family app (student, parent) and the teacher on a phone.
   Entry: MP.mountPhone(host, role). Follows design/DESIGN.md.
   Copy rule: say it with the action, not with a sentence. */
(function () {
  const { h, icon } = MP;
  const ME = 'ahmed'; // the demo child on this phone
  const TEACHER = () => MP.data.teacher.name;

  MP.mountPhone = function (host, role) {
    (host._offs || []).forEach((f) => f());
    host._offs = [];
    host.textContent = '';
    const on = (ev, fn) => host._offs.push(MP.bus.on(ev, fn));

    const status = h('div.p-status', h('span', '9:41'), h('i'), h('span', { style: 'display:flex;gap:5px;align-items:center' }, icon('wifi', 17)));
    const view = h('div.p-view.host');
    const nav = h('div.p-nav');
    const app = h('div.p-app', view, nav);
    host.append(app, status, h('div.p-home'));

    let tab = null;
    const show = (node, kind, o) => {
      app.classList.toggle('immersive', !!(o && o.immersive));
      status.classList.toggle('light', !!(o && o.light));
      return MP.swap(view, node, kind);
    };
    function setNav(tabs) {
      nav.textContent = '';
      app.classList.toggle('nonav', tabs.length < 2);
      tabs.forEach((t) => nav.append(h('button', { 'data-t': t.id, onclick: () => go(t.id) }, h('span.pill', icon(t.icon, 22)), t.label)));
      nav._tabs = tabs;
    }
    function go(id, kind) {
      const t = nav._tabs.find((x) => x.id === id);
      tab = id;
      nav.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b.dataset.t === id));
      t.open(kind || 'fade');
    }
    const topBar = (title, back, right) => h('div.p-top', h('button.p-ib', { onclick: back, 'aria-label': 'Back' }, icon('left')), h('div.ttl.clip', title), right || h('div', { style: 'width:48px' }));
    const autoHide = (scr) => { let t; const wake = () => { scr.classList.remove('quiet'); clearTimeout(t); t = setTimeout(() => scr.classList.add('quiet'), 3200); }; wake(); scr._cleanup = () => clearTimeout(t); return wake; };
    const sec = (title, right) => h('div.p-sec', h('div.over', title), right);
    const head = (small, big, right) => h('div.p-head', h('div.grow', h('div.over', small), h('h1.t-xxl', big)), right);

    /* =================== STUDENT =================== */
    const S = MP.student(ME);
    let readDone = false;

    function sHome(kind) {
      const done = h('button.btn.quiet', { onclick: () => { readDone = !readDone; paint(); } });
      const paint = () => { done.textContent = ''; done.append(icon('check', 20), readDone ? 'Read today' : 'Done'); done.classList.toggle('ghost', readDone); };
      paint();
      const words = S.repeats.map((r) => r.id).concat(S.past).slice(0, 3);
      const scr = h('div', h('div.scroll', h('div.p-pad.stagger',
        head('Saturday', MP.first(S), MP.avatar(S.name, 'lg')),
        h('div.p-today',
          h('div', h('div.t-xxl', 'At-Tariq'), h('div.muted', 'Ayah 1–17')),
          h('button.btn.big', { onclick: () => sReader(S.task.page, 'forward') }, 'Read'),
          done),
        sec('Go over'),
        h('div.p-words', words.map((id) => h('button.p-word', { onclick: () => sReader(S.task.page, 'forward', id), 'aria-label': 'Show this word on the page' }, MP.wordCrop(S.task.page, id, 44)))),
        h('div.card.row', MP.avatar(TEACHER(), 'lg'), h('div.grow', h('div.b', 'Lesson at 5:30 pm'), h('div.muted.t-xs', TEACHER())))
      )));
      show(scr, kind);
    }

    function sReader(page, kind, focusId) {
      const scr = h('div.p-reader');
      const title = h('div.ttl.clip'), sub = h('div.t-xs.hint');
      const qp = MP.QuranPage({ page, tappable: true,
        onTurn: async (n) => { title.textContent = await MP.pageTitle(n); sub.textContent = 'Page ' + n; },
        onWord: async (w, el) => {
          scr.querySelectorAll('.qw.sel').forEach((x) => x.classList.remove('sel')); el.classList.add('sel');
          const [s, a] = w.id.split(':'); const v = await MP.verses(); const name = await MP.surahName(s);
          MP.sheet(host, h('div.col.gap4',
            h('div', { style: 'display:flex;justify-content:center;padding:8px 0' }, MP.wordCrop(qp.page, w.id, 64)),
            h('div.col.gap1', h('div.over', name + ' · ' + a), h('div', { style: 'font-size:18px;line-height:1.55' }, v[s + ':' + a] || ''))
          ), { onClose: () => el.classList.remove('sel') });
        } });
      const english = h('button.p-pill', { onclick: async () => {
        const v = await MP.verses(); const refs = [...new Set(qp.data.words.map((w) => MP.ref(w.id)))];
        MP.sheet(host, h('div.col.gap4', refs.map((r) => h('div.row', { style: 'align-items:flex-start' }, h('div.over', { style: 'width:22px;padding-top:2px' }, r.split(':')[1]), h('div.grow', v[r] || ''))), h('div.t-xs.hint', 'Talal Itani · ClearQuran')));
      } }, 'English');
      const top = h('div.p-chrome.top', h('button.p-ib', { onclick: () => go('today', 'back'), 'aria-label': 'Back' }, icon('left')), h('div.grow', title, sub));
      const bot = h('div.p-chrome.bot', h('button.p-ib', { onclick: () => qp.next(), 'aria-label': 'Next page' }, icon('left')), english, h('button.p-ib', { onclick: () => qp.prev(), 'aria-label': 'Previous page' }, icon('right')));
      scr.append(h('div.p-pagearea', qp.el), top, bot);
      const wake = autoHide(scr);
      qp.el.addEventListener('click', () => (scr.classList.contains('quiet') ? wake() : scr.classList.add('quiet')));
      top.addEventListener('click', wake); bot.addEventListener('click', wake);
      show(scr, kind || 'fade', { immersive: true });
      if (focusId) setTimeout(() => { const el = scr.querySelector(`.qw[data-id="${focusId}"]`); if (el) { el.classList.add('sel'); setTimeout(() => el.classList.remove('sel'), 2200); } }, 500);
    }

    function sIncoming() {
      const scr = h('div.p-call',
        h('div.col.gap1', { style: 'align-items:center' }, h('div.t-xxl', TEACHER()), h('div', { style: 'opacity:.7' }, 'Lesson')),
        h('div.p-ring', MP.avatar(TEACHER(), 'xl')),
        h('div.col', { style: 'width:100%' },
          h('button.btn.big.answer', { onclick: () => MP.bus.emit('call.answer', {}) }, icon('phone', 22), 'Answer'),
          h('button.btn.ghost', { onclick: () => MP.bus.emit('call.decline', {}) }, 'Not now')));
      show(scr, 'up', { immersive: true, light: true });
    }

    /* The child's view of a live lesson: the page, the teacher small above it, nothing else. */
    function liveView(o) {
      const scr = h('div.p-reader');
      const L = MP.lesson, st = MP.student(L.student || ME);
      const qp = MP.QuranPage({ page: L.page || st.task.page, tappable: false });
      qp.lock(true);
      if (L.from) qp.range(L.from, L.to);
      L.marks.forEach((m) => qp.mark(m.word_id));
      qp.hide(L.hidden);
      const pip = h('div.vtile.p-pip', MP.avatar(TEACHER()));
      const chip = h('div.p-listen');
      function paintParent(v) { chip.textContent = ''; if ((v === undefined ? MP.lesson.parent : v) || o.parentSelf) chip.append(h('span.chip.gold', icon('ear', 15), o.parentSelf ? 'Listening' : 'Mum is listening')); }
      paintParent();
      const offs = [
        MP.bus.on('page.goto', (p) => qp.go(p.page)),
        MP.bus.on('range.set', (p) => qp.range(p.from_word, p.to_word)),
        MP.bus.on('mark.add', (p) => qp.mark(p.word_id)),
        MP.bus.on('mark.remove', (p) => { const m = MP.lesson.marks.find((x) => x.id === p.id); if (m) qp.unmark(m.word_id); }),
        MP.bus.on('text.hidden', (p) => qp.hide(p.hidden)),
        MP.bus.on('parent.listening', (p) => paintParent(p.on))
      ];
      const conn = h('div.p-conn', h('div.wave.pine', h('i'), h('i'), h('i'), h('i')));
      setTimeout(() => conn.classList.add('gone'), 900);
      scr.append(h('div', { class: o.pageClass || 'p-lessonpage' }, qp.el), pip, chip, conn);
      scr._offs = offs;
      return scr;
    }
    function sLesson() {
      const scr = liveView({});
      let muted = false;
      const mute = h('button.btn.round.big.quiet', { 'aria-label': 'Mute' }), muteLab = h('div.lab');
      const paint = () => { mute.textContent = ''; mute.append(icon(muted ? 'micOff' : 'mic', 26)); mute.classList.toggle('danger', muted); mute.classList.toggle('quiet', !muted); muteLab.textContent = muted ? 'Muted' : 'Mute'; };
      mute.onclick = () => { muted = !muted; paint(); };
      const bot = h('div.p-chrome.bot', h('div.p-callbtns',
        h('div', mute, muteLab),
        h('div', h('button.btn.round.big.danger', { onclick: () => MP.bus.emit('session.end', {}), 'aria-label': 'Leave' }, icon('phoneOff', 26)), h('div.lab', 'Leave'))));
      paint();
      scr.append(bot);
      const wake = autoHide(scr); const stop = scr._cleanup;
      scr._cleanup = () => { stop(); scr._offs.forEach((f) => f()); };
      scr.addEventListener('click', () => (scr.classList.contains('quiet') ? wake() : scr.classList.add('quiet')));
      bot.addEventListener('click', (e) => { e.stopPropagation(); wake(); });
      show(scr, 'fade', { immersive: true });
    }
    function sAfter(words, page) {
      const scr = h('div.p-done', h('div.col.gap4.stagger', { style: 'align-items:center;width:100%' },
        h('div.p-seal', icon('check', 34)),
        h('div.t-xl', 'Finished'),
        h('div.card', { style: 'width:100%;text-align:left' }, h('div.over', 'Next'), h('div.b', 'At-Tariq · 11–17')),
        words.length ? h('div.col.gap2', { style: 'width:100%;text-align:left' }, h('div.over', 'Go over'), h('div.p-words', words.slice(0, 3).map((id) => h('div.p-word', MP.wordCrop(page, id, 44))))) : null,
        h('button.btn.big', { style: 'width:100%', onclick: () => go('today', 'fade') }, 'Done')));
      show(scr, 'fade', { immersive: true });
    }

    /* =================== PARENT (one screen, plus messages) =================== */
    function pHome(kind) {
      const live = MP.lesson.active && (MP.lesson.student || ME) === ME;
      const u = MP.data.updates.find((x) => x.student === ME && x.status === 'sent');
      let simple = false;
      const body = h('div');
      const SI = ['check', 'book', 'flag', 'right'];
      const paintU = () => { body.textContent = ''; body.append(simple ? h('div.p-simple', u.simple.map((t, i) => h('div.r', { style: `animation-delay:${i * 50}ms` }, h('div.ic', icon(SI[i], 24)), t))) : h('div', { style: 'font-size:17px;line-height:1.55' }, u.text)); };
      const seg = h('div.seg', h('button.on', { onclick: (e) => pick(e, false) }, 'Full'), h('button', { onclick: (e) => pick(e, true) }, 'Simple'));
      const pick = (e, v) => { simple = v; seg.querySelectorAll('button').forEach((b) => b.classList.remove('on')); e.target.classList.add('on'); paintU(); };
      if (u) paintU();
      const days = ['Sat', 'Sun', 'Tue', 'Wed', 'Sat', 'Sun'];
      const last = MP.data.thread[MP.data.thread.length - 1];
      const scr = h('div', h('div.scroll', h('div.p-pad.stagger',
        head(S.track + ' · ' + MP.data.org, MP.first(S), MP.avatar(S.name, 'lg')),
        live ? h('div.p-live', h('div.wave', h('i'), h('i'), h('i'), h('i')), h('div.grow.b', 'In a lesson now'), h('button.btn', { onclick: pListen }, 'Listen'))
             : h('div.card.row', icon('clock', 22), h('div.grow', h('div.b', 'Lesson at 5:30 pm'), h('div.muted.t-xs', 'Today'))),
        h('button.card.tap.row', { style: 'text-align:left;width:100%', onclick: pChat }, MP.avatar(TEACHER(), 'lg'),
          h('div.grow', { style: 'min-width:0' }, h('div.b', TEACHER()), h('div.muted.t-xs.clip', last.text)), icon('message', 20)),
        sec('Last six lessons'),
        h('div.card', h('div.p-week', S.att.map((a, i) => h('div.d', h('div.b', { class: a === 'p' ? '' : a }, icon(S.attMode[i] === 'm' ? 'mosque' : 'phone', 20)), days[i])))),
        u ? sec('Sunday’s update', seg) : null,
        u ? h('div.card.col.gap4', body,
          h('button.btn.sm.quiet', { style: 'align-self:flex-start', onclick: () => { try { speechSynthesis.cancel(); speechSynthesis.speak(new SpeechSynthesisUtterance(u.text)); } catch (e) {} } }, icon('speaker', 17), 'Listen')) : null
      )));
      show(scr, kind);
    }
    function pListen() {
      MP.bus.emit('parent.listening', { on: true });
      const scr = liveView({ parentSelf: true, pageClass: 'p-listenpage' });
      scr.append(h('div.p-listenbar',
        h('div.row', h('div.wave.pine', h('i'), h('i'), h('i'), h('i')), h('div.grow', h('div.b', MP.first(S) + '’s lesson'), h('div.t-xs.muted', 'Your mic is off'))),
        h('button.btn.quiet', { onclick: () => { MP.bus.emit('parent.listening', { on: false }); go('home', 'fade'); } }, 'Stop')));
      scr._cleanup = () => scr._offs.forEach((f) => f());
      show(scr, 'up', { immersive: true });
    }
    function pChat() {
      const list = h('div.p-chat');
      const add = (m, anim) => { list.append(h('div.p-msg', { class: (m.from === 'parent' ? 'me' : '') + (anim ? ' new' : '') }, m.text, h('small', m.when))); list.scrollTop = 1e6; };
      MP.data.thread.forEach((m) => add(m));
      const input = h('input.input', { placeholder: 'Message', onkeydown: (e) => e.key === 'Enter' && send() });
      const send = () => { const t = input.value.trim(); if (!t) return; const m = { from: 'parent', text: t, when: 'Now' }; MP.data.thread.push(m); add(m, true); input.value = ''; };
      const scr = h('div.p-chatscr', topBar(TEACHER(), () => go('home', 'back'), MP.avatar(TEACHER())), list,
        h('div.p-compose', input, h('button.btn.round', { onclick: send, 'aria-label': 'Send' }, icon('send', 20))));
      show(scr, 'forward', { immersive: true });
      setTimeout(() => (list.scrollTop = 1e6), 0);
    }

    /* =================== TEACHER (phone) =================== */
    const callable = (s) => !!s.parent.consent;
    let live = null;    // the running lesson: { id, restore }
    let pending = null; // pupil being rung
    const startCall = (id) => (live ? live.restore() : tCall(id));
    const startHere = (id) => (live ? live.restore() : tTeach(id, true));

    function tToday(kind) {
      const next = MP.student('ahmed');
      const queue = MP.data.calls.filter((c) => c.when === 'Today' && c.status === 'upcoming');
      const need = MP.data.students.filter((s) => s.attention).sort((a, b) => b.level - a.level).slice(0, 3);
      const scr = h('div', h('div.scroll', h('div.p-pad.stagger',
        head('Sat 28 Nov', 'Today'),
        h('div.p-hero', h('div.row', MP.avatar(next.name, 'lg on'), h('div.grow', h('div.t-l', next.name), h('div.muted.t-xs', '5:30 pm · ' + next.task.label))),
          h('div.muted', next.last.note),
          h('div.row', h('button.btn.big.grow', { onclick: () => startCall(next.id) }, icon('phone', 20), 'Call'), h('button.btn.big.quiet', { onclick: () => startHere(next.id) }, 'In person'))),
        sec('Later'),
        h('div.card', { style: 'padding:0' }, h('div.list', queue.map((c) => { const s = MP.student(c.student); return h('div.item', h('div.b', { style: 'width:48px' }, c.time), MP.avatar(s.name), h('div.grow', h('div.b.clip', MP.first(s)), h('div.muted.t-xs.clip', s.task.label)),
          h('button.btn.round.quiet', { onclick: () => startCall(s.id), 'aria-label': 'Call ' + s.name }, icon('phone', 20))); }))),
        sec('Needs you'),
        h('div.card', { style: 'padding:0' }, h('div.list', need.map((s) => h('button.item', { onclick: () => tStudent(s.id) }, MP.avatar(s.name), h('div.grow', h('div.b', s.name), h('div.t-xs.clay', s.attention)), icon('right', 18)))))
      )));
      show(scr, kind);
    }
    function tStudents(kind) {
      const list = h('div.list');
      const paint = (q) => { list.textContent = ''; MP.data.students.filter((s) => s.name.toLowerCase().includes(q)).forEach((s) => list.append(h('button.item', { onclick: () => tStudent(s.id) },
        MP.avatar(s.name, s.online ? 'on' : ''), h('div.grow', h('div.b.clip', s.name), h('div.muted.t-xs.clip', s.task.label)), s.attention ? h('span.dot.clay') : null, icon('right', 18)))); };
      paint('');
      const scr = h('div', h('div.scroll', h('div.p-pad',
        head(MP.data.students.length + ' pupils', 'Students'),
        h('input.input', { placeholder: 'Search', oninput: (e) => paint(e.target.value.toLowerCase()) }),
        h('div.card.stagger', { style: 'padding:0' }, list))));
      show(scr, kind);
    }
    function tStudent(id) {
      const s = MP.student(id);
      const scr = h('div', topBar(s.name, () => go(tab, 'back'), MP.avatar(s.name)), h('div.scroll', h('div.p-pad.stagger', { style: 'padding-top:0' },
        h('div.p-hero', h('div', h('div.t-l', s.task.label), h('div.muted.t-xs', s.task.kind + ' · due ' + s.task.due)),
          callable(s) ? h('div.row', h('button.btn.grow', { onclick: () => startCall(id) }, icon('phone', 20), 'Call'), h('button.btn.quiet', { onclick: () => startHere(id) }, 'In person'))
                      : h('div.chip.gold', icon('clock', 15), 'Parent hasn’t accepted yet')),
        h('div.card.col.gap1', h('div.over', s.last.when), h('div', s.last.note)),
        s.repeats.length ? h('div.col.gap2', sec('Coming back'), h('div.card', { style: 'padding:0' }, h('div.list', s.repeats.map((r) => h('div.item', h('div', { style: 'width:92px;display:flex;justify-content:center' }, MP.wordCrop(s.task.page, r.id, 38)), h('div.grow.b', MP.MISTAKE[r.type].label), h('div.muted.t-xs', r.times + '×')))))) : null,
        sec('Attendance'), h('div.card', h('div.att', s.att.map((a) => h('i', { class: a }, a === 'p' ? '' : a.toUpperCase())))),
        sec('Parent'), h('div.card.row', MP.avatar(s.parent.name), h('div.grow', h('div.b', s.parent.name), h('div.muted.t-xs', s.parent.lang))),
        s.notes.length ? h('div.col.gap2', sec('Notes'), s.notes.map((n) => h('div.card.col.gap1', h('div.over', n.kind), h('div', n.text)))) : null
      )));
      show(scr, 'forward', { immersive: true });
    }
    function tCall(id) {
      pending = id;
      const s = MP.student(id);
      const scr = h('div.p-call',
        h('div.col.gap1', { style: 'align-items:center' }, h('div.t-xxl', s.name), h('div', { style: 'opacity:.7' }, 'Calling…')),
        h('div.p-ring', MP.avatar(s.name, 'xl')),
        h('button.btn.big.danger', { style: 'width:100%', onclick: () => MP.bus.emit('call.decline', {}) }, icon('phoneOff', 22), 'Cancel'));
      show(scr, 'up', { immersive: true, light: true });
      MP.bus.emit('call.ring', { student: id });
    }

    /* The lesson lives in its own layer above the app, so the teacher can step out of it
       (to check a record or approve an update) without ending the call. A bubble brings it back. */
    function tTeach(id, inPerson) {
      const s = MP.student(id), made = [];
      const hifz = s.track === 'Hifz';
      const scr = h('div.p-reader', { style: 'position:absolute;inset:0' });
      const layer = h('div.p-layer', scr);
      const clock = h('span', '0:00'), clock2 = h('div.t-xs', { style: 'opacity:.75' }, '0:00');
      let secs = 0;
      const tick = setInterval(() => { secs++; const t = Math.floor(secs / 60) + ':' + String(secs % 60).padStart(2, '0'); clock.textContent = t; clock2.textContent = t; }, 1000);
      const count = h('span.chip', 'No marks');
      const paintCount = () => { count.textContent = made.length ? made.length + (made.length === 1 ? ' mark' : ' marks') : 'No marks'; };
      const qp = MP.QuranPage({ page: s.task.page, tappable: true, onWord: (w, el) => {
        const ex = made.find((m) => m.word_id === w.id);
        if (ex) { made.splice(made.indexOf(ex), 1); qp.unmark(w.id); MP.bus.emit('mark.remove', { id: ex.id }); return paintCount(); }
        el.classList.add('sel');
        const sh = MP.sheet(host, h('div.col.gap4', h('div', { style: 'display:flex;justify-content:center' }, MP.wordCrop(qp.page, w.id, 56)),
          h('div.p-marktypes', Object.entries(MP.MISTAKE).map(([k, m]) => h('button', { onclick: () => { const mk = { id: MP.uid(), word_id: w.id, type: k }; made.push(mk); qp.mark(w.id); MP.bus.emit('mark.add', mk); paintCount(); sh.close(); } },
            icon(m.icon, 22), h('div.b', m.label))))), { onClose: () => el.classList.remove('sel') });
      } });
      qp.range(s.task.from, s.task.to); qp.past(s.repeats.map((r) => r.id));
      if (!inPerson) { MP.bus.emit('page.goto', { page: s.task.page }); MP.bus.emit('range.set', { from_word: s.task.from, to_word: s.task.to }); }

      const restore = () => { layer.classList.remove('min'); bubble.classList.remove('on'); };
      const bubble = h('button.p-bubble', { onclick: restore, 'aria-label': 'Back to the lesson' }, MP.avatar(s.name), h('div', h('div.b', MP.first(s)), clock2), inPerson ? null : h('div.wave', h('i'), h('i'), h('i'), h('i')));
      const minimise = () => { layer.classList.add('min'); bubble.classList.add('on'); };
      const close = () => { clearInterval(tick); layer.classList.add('min'); bubble.classList.remove('on'); setTimeout(() => { layer.remove(); bubble.remove(); }, 380); live = null; };
      const end = () => { const sh = MP.sheet(host, h('div.col.gap4', h('div.t-l', 'Finish'), h('div.muted', s.task.label + ' · ' + (made.length ? made.length + (made.length === 1 ? ' mark' : ' marks') : 'no marks')),
        h('div.seg', { style: 'align-self:flex-start' }, h('button.on', 'Done'), h('button', 'Repeat')),
        h('div.col.gap1', h('div.over', 'Next'), h('input.input', { value: s.task.label })),
        h('button.btn.big', { onclick: () => { sh.close(); if (!inPerson) MP.bus.emit('session.end', {}); close(); go('today', 'fade'); MP.toast(host, 'Saved'); } }, 'Finish'))); };
      const hideLab = h('span', 'Hide from ' + MP.first(s));
      const hide = hifz ? h('button.p-pill', { onclick: (e) => { const b = e.currentTarget, v = !b.classList.contains('on'); b.classList.toggle('on', v); hideLab.textContent = (v ? 'Hidden from ' : 'Hide from ') + MP.first(s); if (!inPerson) MP.bus.emit('text.hidden', { hidden: v }); } }, icon('eyeOff', 18), hideLab) : null;
      const sync = () => setTimeout(() => !inPerson && qp.page && MP.lesson.page !== qp.page && MP.bus.emit('page.goto', { page: qp.page }), 60);
      scr.append(
        h('div.p-chrome.top', { style: 'background:var(--paper)' }, h('button.p-ib', { onclick: minimise, 'aria-label': 'Keep the lesson running and go back' }, icon('down')),
          h('div.grow', h('div.ttl.clip', s.name), h('div.t-xs.hint', s.task.label)), h('span.chip.pine', icon(inPerson ? 'mosque' : 'phone', 15), clock)),
        h('div.p-tpage', qp.el),
        h('div.p-tstrip', h('button.p-ib', { onclick: () => { qp.next(); sync(); }, 'aria-label': 'Next page' }, icon('left')), hide || count, h('button.p-ib', { onclick: () => { qp.prev(); sync(); }, 'aria-label': 'Previous page' }, icon('right')), h('button.btn.danger', { style: 'min-height:44px;padding:0 16px', onclick: end }, 'Finish')));
      if (hide) scr.append(h('div.p-tcount', count));
      qp.el.addEventListener('pointerup', sync);
      host.append(layer, bubble);
      live = { id, restore };
      /* the app underneath goes back to Today, ready for when the teacher steps out */
      setTimeout(() => go('today', 'fade'), 400);
    }
    function tUpdates(kind) {
      const list = h('div.col');
      const paint = () => { list.textContent = ''; const d = MP.data.updates.filter((u) => u.status === 'draft');
        if (!d.length) list.append(h('div.card.flat', { style: 'text-align:center;padding:32px' }, h('div.b', 'All sent')));
        d.forEach((u) => { const s = MP.student(u.student); list.append(h('div.card.col', h('div.row', MP.avatar(s.name), h('div.grow', h('div.b', MP.first(s)), h('div.t-xs.muted', 'To ' + s.parent.name))), h('div', u.text),
          h('div.row', h('button.btn.grow', { onclick: () => { u.status = 'sent'; u.when = 'Today'; MP.toast(host, 'Sent'); paint(); } }, 'Approve'), h('button.btn.quiet', { 'aria-label': 'Edit' }, icon('edit', 18))))); }); };
      paint();
      show(h('div', h('div.scroll', h('div.p-pad.stagger', head('For parents', 'Updates'), list))), kind);
    }

    /* =================== wiring =================== */
    if (role === 'student') {
      setNav([{ id: 'today', label: 'Today', icon: 'home', open: sHome }]);
      go('today');
      on('call.ring', () => sIncoming());
      on('call.answer', () => sLesson());
      on('call.decline', () => go('today', 'fade'));
      on('session.end', () => { if (!MP.lesson.active) return; const st = MP.student(MP.lesson.student || ME); sAfter(MP.lesson.marks.map((m) => m.word_id), MP.lesson.page || st.task.page); });
      if (MP.lesson.active) sLesson(); else if (MP.lesson.ringing) sIncoming();
    } else if (role === 'parent') {
      setNav([{ id: 'home', label: 'Home', icon: 'home', open: pHome }]);
      go('home');
      on('call.answer', () => setTimeout(() => !app.classList.contains('immersive') && pHome('fade'), 50));
      on('session.end', () => setTimeout(() => go('home', 'fade'), 50));
    } else {
      setNav([{ id: 'today', label: 'Today', icon: 'home', open: tToday }, { id: 'students', label: 'Students', icon: 'users', open: tStudents }, { id: 'updates', label: 'Updates', icon: 'message', open: tUpdates }]);
      go('today');
      on('call.answer', () => { if (pending) { const id = pending; pending = null; tTeach(id, false); } });
      on('call.decline', () => { if (pending) { pending = null; go('today', 'fade'); MP.toast(host, 'No answer'); } });
    }
  };
})();
