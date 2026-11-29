/* Madrasa Platform prototype — the teacher's desktop workspace.
   MP.mountDesktop(host): rail + six destinations + the live lesson, which can be
   minimised to a call bubble while the teacher keeps working.
   Uses only core.js helpers and MP.data (made-up people). Quran text comes only
   from the page images, MP.wordCrop and MP.pageTitle; nothing here types it. */
(function () {
  const h = MP.h, ic = MP.icon, D = MP.data;
  const Q = new URLSearchParams(location.search);

  const NAV = [['today', 'Today', 'home'], ['students', 'Students', 'users'], ['classes', 'Classes', 'grid'],
    ['calls', 'Calls', 'phone'], ['register', 'Register', 'register'], ['updates', 'Updates', 'message']];
  const NAV_KEYS = NAV.map((n) => n[0]);
  const PAST_RANK = { Today: 0, Fri: 1, Thu: 2, Wed: 3, Tue: 4, Mon: 5, Sun: 6, Sat: 7 };
  const NEXT_RANK = { Today: 0, Tomorrow: 1, Sun: 2, Mon: 3, Tue: 4 };
  const ATT = { p: 'Present', l: 'Late', a: 'Absent', n: 'Not started' };
  const ATT_LETTER = { p: 'P', l: 'L', a: 'A', n: '–' };
  const DATE = new Date().toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' }).replace(',', '');
  const pad2 = (n) => String(n).padStart(2, '0');
  const nowHM = () => { const d = new Date(); return pad2(d.getHours()) + ':' + pad2(d.getMinutes()); };
  const plural = (n, w, p) => n + ' ' + (n === 1 ? w : p || w + 's');
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const klass = (id) => D.classes.find((c) => c.id === id);
  const pupilsOf = (cid) => D.students.filter((s) => s.cls === cid);
  const surahOf = (id) => +id.split(':')[0];
  const ayahOf = (id) => +id.split(':')[1];
  const dayLabel = (w) => (w === 'Today' ? 'Today' : w);

  const isUp = (c) => c.status === 'next' || c.status === 'upcoming';
  const todayQueue = () => D.calls.filter((c) => c.when === 'Today' && isUp(c)).sort((a, b) => a.time.localeCompare(b.time));
  const upcomingAll = () => D.calls.filter(isUp).sort((a, b) => (NEXT_RANK[a.when] ?? 9) - (NEXT_RANK[b.when] ?? 9) || a.time.localeCompare(b.time));
  const missedCalls = () => D.calls.filter((c) => c.status === 'missed');
  const historyCalls = () => D.calls.filter((c) => c.status === 'done' || c.status === 'dropped')
    .sort((a, b) => (PAST_RANK[a.when] ?? 9) - (PAST_RANK[b.when] ?? 9) || b.time.localeCompare(a.time));
  const drafts = () => D.updates.filter((u) => u.status === 'draft');

  MP.mountDesktop = function (host) {
    host.textContent = '';
    host.classList.add('d-root');
    const S = {
      dest: 'today', sel: 'ahmed', filter: 'all', cls: 'all', q: '', classOpen: null, tab: 'upcoming',
      upd: null, updMode: 'full', inLesson: false, min: false, live: null,
      register: {}, regSrc: {}, regEdit: {}, regLog: [], regDone: {}
    };
    D.students.forEach((s) => {
      const v = s.att[s.att.length - 1];
      S.register[s.id] = v;
      S.regSrc[s.id] = v === 'n' ? '' : 'Mosque register';
    });

    const toast = (t) => MP.toast(host, t);
    const dialog = (content, opts) => MP.sheet(host, h('div.d-dlg', content), opts);
    const scale = () => host.getBoundingClientRect().width / host.offsetWidth || 1;

    /* ---------- shell ---------- */
    const navItems = NAV.map(([k, label, icon], i) => h('button.d-nav-item', { 'data-k': k, title: `${label}  ${i + 1}`, onclick: () => go(k, { nav: true }) },
      ic(icon, 18), h('span.grow', label), h('span.d-count')));
    const rail = h('nav.d-rail',
      h('div.d-org', h('span.b.clip', D.org)),
      h('div.d-nav', navItems),
      h('div.d-me', MP.avatar(D.teacher.name, 'd-av-s'), h('span.clip', D.teacher.name)));
    const main = h('div.d-main.d-host');
    const layer = h('div.d-layer');
    const app = h('div.d-app', rail, main, layer);
    host.append(app);

    function paintRail() {
      navItems.forEach((b) => {
        b.classList.toggle('on', b.dataset.k === S.dest);
        const n = b.dataset.k === 'calls' ? missedCalls().length : b.dataset.k === 'updates' ? drafts().length : 0;
        b.lastChild.textContent = n ? String(n) : '';
      });
    }
    let screenNode = null;
    function go(dest, o) {
      o = o || {};
      closeMenu();
      const a = NAV_KEYS.indexOf(S.dest), b = NAV_KEYS.indexOf(dest);
      const kind = o.kind || (b > a ? 'forward' : b < a ? 'back' : 'fade');
      S.dest = dest; paintRail();
      screenNode = MP.swap(main, SCREENS[dest](o), kind);
    }
    const refresh = () => go(S.dest, { kind: 'fade' });

    /* workspace shortcuts: 1–6 switch destination, up/down move the focused row */
    document.addEventListener('keydown', (e) => {
      if (!host.isConnected || (S.inLesson && !S.min)) return;
      if (host.querySelector('.dialog:not(.out)')) return;
      if ((e.metaKey || e.ctrlKey) && e.key === 'Enter' && screenNode && screenNode._approve) { e.preventDefault(); screenNode._approve(); return; }
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      if (e.target && /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)) return;
      if (/^[1-6]$/.test(e.key)) { e.preventDefault(); go(NAV_KEYS[+e.key - 1], { nav: true }); }
      else if ((e.key === 'ArrowDown' || e.key === 'ArrowUp') && screenNode && screenNode._move) { e.preventDefault(); screenNode._move(e.key === 'ArrowDown' ? 1 : -1); }
      else if (e.key === 'Escape') { closeMenu(); if (screenNode && screenNode._esc) screenNode._esc(); }
    });

    /* ---------- shared pieces ---------- */
    const Toolbar = (title, meta, ...right) => h('header.d-tb',
      h('div.d-tb-title', h('h1', title), meta ? h('span.d-meta', meta) : null), h('div.d-tb-right', right));
    const Section = (label, aside, ...kids) => h('section.d-sec', h('div.d-sec-h', h('h2.d-label', label), aside ? h('span.d-meta', aside) : null), kids);
    const Empty = (text) => h('div.d-empty', text);
    const Prop = (label, ...value) => h('div.d-prop', h('dt', label), h('dd', value));
    const Status = (s) => h('span.d-st', { class: s.online ? 'ok' : '' }, h('i'), s.online ? 'Online' : 'Offline');
    const Crop = (page, id, ht) => h('span.d-crop', MP.wordCrop(page, id, ht));
    const kbd = (k) => h('kbd.d-kbd', k);
    function CallBtn(s, size, label) {
      const busy = S.inLesson, mine = busy && S.callee === s.id, ok = !!s.parent.consent && !busy;
      return h('button.btn', { class: size || '', disabled: !ok, title: busy ? 'You are on a call' : s.parent.consent ? '' : 'No parent consent yet',
        onclick: (e) => { e.stopPropagation(); startLesson(s.id, 'call'); } }, mine ? null : ic('phone', 15), mine ? 'On a call' : label || 'Call');
    }
    const PersonBtn = (s, size) => h('button.btn.line', { class: size || '', disabled: S.inLesson, onclick: (e) => { e.stopPropagation(); startLesson(s.id, 'person'); } }, 'In person');
    function Seg(options, value, onPick, cls) {
      const el = h('div.seg', { class: cls || '' });
      const paint = () => el.replaceChildren(...options.map(([k, l]) => h('button', { class: (k === value ? 'on ' : '') + 'v-' + k, type: 'button',
        onclick: () => { if (k === value) return; const from = value; value = k; paint(); onPick(k, from); } }, l)));
      paint();
      return el;
    }
    /* list with a focused row that follows clicks and the arrow keys */
    function focusList(listEl, rowSel, getId, onPick) {
      return (d) => {
        const rows = [...listEl.querySelectorAll(rowSel)];
        if (!rows.length) return;
        let i = rows.findIndex((r) => r.classList.contains('sel'));
        i = clamp(i + d, 0, rows.length - 1);
        rows[i].scrollIntoView({ block: 'nearest' });
        onPick(getId(rows[i]));
      };
    }

    /* small dropdown menu anchored to a button */
    let menu = null;
    function closeMenu() { if (menu) { const m = menu; m.classList.add('out'); setTimeout(() => m.remove(), 140); menu = null; } }
    function Menu(anchor, items) {
      closeMenu();
      const m = h('div.d-menu', items.map(([label, fn, k]) => h('button.d-menu-item', { onclick: () => { closeMenu(); fn(); } }, h('span.grow', label), k ? kbd(k) : null)));
      host.append(m);
      const sc = scale(), hr = host.getBoundingClientRect(), r = anchor.getBoundingClientRect();
      m.style.top = (r.bottom - hr.top) / sc + 6 + 'px';
      m.style.left = Math.max(8, (r.right - hr.left) / sc - m.offsetWidth) + 'px';
      menu = m;
      setTimeout(() => host.addEventListener('pointerdown', function off(e) { if (!m.contains(e.target)) { closeMenu(); host.removeEventListener('pointerdown', off); } }), 0);
    }

    /* =====================================================================
       1. TODAY
       ===================================================================== */
    function Today() {
      const q = todayQueue(), next = q[0], dr = drafts();
      const left = [];
      if (next) {
        const s = MP.student(next.student);
        left.push(Section('Up next', null,
          h('div.d-up',
            h('div.d-up-h', MP.avatar(s.name, s.online ? 'on' : ''),
              h('div.grow', h('div.d-up-name', s.name), h('div.d-meta', `${next.time} · ${klass(s.cls).name}`)),
              PersonBtn(s), CallBtn(s)),
            h('dl.d-props',
              Prop('Task', s.task.label, h('span.d-meta', ` · p. ${s.task.page}`)),
              Prop('Last lesson', s.last.note, h('span.d-meta', ` · ${s.last.when}`)),
              s.repeats.length ? Prop('Coming back', h('span.d-crops', s.repeats.map((r) => h('span.d-cropi', Crop(s.task.page, r.id, 26), h('span.d-meta', `${MP.MISTAKE[r.type].label} ${r.times}×`))))) : null))));
      }
      left.push(Section('Calls today', q.length ? String(q.length) : null,
        q.length ? h('div.d-rows.stagger', q.map((c, i) => {
          const s = MP.student(c.student);
          return h('div.d-row.tap', { onclick: () => go('students', { id: s.id }) },
            h('span.d-time', c.time), MP.avatar(s.name, 'd-av-s' + (s.online ? ' on' : '')),
            h('span.d-w160.b.clip', s.name), h('span.grow.d-meta.clip', s.task.label), Status(s), CallBtn(s, 'sm'));
        })) : Empty('No more calls today')));

      const att = D.students.filter((s) => s.level > 0).sort((a, b) => b.level - a.level).slice(0, 5);
      const todo = [];
      if (dr.length) todo.push(Todo(`Approve ${plural(dr.length, 'update')}`, dr.map((u) => MP.first(MP.student(u.student))).join(', '), h('button.btn.sm.line', { onclick: () => go('updates') }, 'Review')));
      const open = D.classes.filter((c) => !S.regDone[c.id]);
      if (open.length) todo.push(Todo('Confirm register', plural(open.length, 'class', 'classes'), h('button.btn.sm.line', { onclick: () => go('register') }, 'Open')));
      const byStudent = {};
      missedCalls().forEach((c) => (byStudent[c.student] = byStudent[c.student] || []).push(c));
      Object.keys(byStudent).forEach((id) => {
        const s = MP.student(id), cs = byStudent[id];
        todo.push(Todo(`${MP.first(s)} · ${plural(cs.length, 'missed call')}`, `${cs[0].reason}, ${cs[0].time}`, CallBtn(s, 'sm', 'Call back')));
      });
      D.students.filter((s) => !s.parent.consent).forEach((s) => todo.push(Todo(`${MP.first(s)} · no consent yet`, s.parent.name, h('button.btn.sm.line', { onclick: () => go('students', { id: s.id }) }, 'Open'))));

      const right = [
        Section('Needs attention', null, att.length ? h('div.d-rows.stagger', att.map((s) => h('button.d-row', { onclick: () => go('students', { id: s.id }) },
          MP.avatar(s.name, 'd-av-s'), h('span.grow.d-two', h('span.b.clip', s.name), h('span.d-meta.clip', s.attention))))) : Empty('Nobody right now')),
        Section('To do', null, todo.length ? h('div.d-rows.stagger', todo) : Empty('All done'))];
      return h('div.d-screen', Toolbar('Today', DATE), h('div.scroll', h('div.d-today', h('div.d-col', left), h('div.d-col', right))));
    }
    const Todo = (title, sub, btn) => h('div.d-row', h('div.grow.d-two', h('span.b.clip', title), h('span.d-meta.clip', sub)), btn);

    /* =====================================================================
       2. STUDENTS
       ===================================================================== */
    function Students(o) {
      if (o.id) S.sel = o.id;
      const listEl = h('div.d-list');
      const detail = h('div.d-detail.d-host');
      const select = h('select.input.d-select', { 'aria-label': 'Class', onchange: (e) => { S.cls = e.target.value; paintList(true); } },
        h('option', { value: 'all' }, 'All classes'), D.classes.map((c) => h('option', { value: c.id }, c.name)));
      select.value = S.cls;
      const search = h('input.input.d-search', { type: 'search', placeholder: 'Search', 'aria-label': 'Search pupils', value: S.q,
        oninput: (e) => { S.q = e.target.value; paintList(false); } });
      const countEl = h('span');
      const matches = (s) => (S.filter === 'all' || (S.filter === 'attn' ? s.level > 0 : s.track === S.filter)) &&
        (S.cls === 'all' || s.cls === S.cls) && (!S.q || s.name.toLowerCase().includes(S.q.toLowerCase().trim()));
      function paintList(anim) {
        const xs = D.students.filter(matches);
        countEl.textContent = String(xs.length);
        listEl.classList.toggle('stagger', !!anim);
        listEl.replaceChildren(...(xs.length ? xs.map(Row) : [Empty('No matches')]));
      }
      const Row = (s) => h('button.d-li', { class: s.id === S.sel ? 'sel' : '', 'data-id': s.id, onclick: () => pick(s.id) },
        MP.avatar(s.name, 'd-av-m' + (s.online ? ' on' : '')),
        h('div.grow.d-two', h('span.row.gap2', h('span.b.clip', s.name), s.level > 0 ? h('i.d-flag', { title: 'Needs attention' }) : null),
          h('span.d-meta.clip', s.attention || (s.parent.consent ? s.task.label : 'No consent yet'))),
        h('span.d-meta.d-tnum', s.time || ''));
      function pick(id) {
        if (id === S.sel) return;
        S.sel = id;
        listEl.querySelectorAll('.d-li').forEach((r) => r.classList.toggle('sel', r.dataset.id === id));
        MP.swap(detail, Record(MP.student(id)), 'fade');
      }
      paintList(true);
      MP.swap(detail, Record(MP.student(S.sel)), 'fade');
      const scr = h('div.d-screen',
        Toolbar('Students', countEl,
          Seg([['all', 'All'], ['Reading', 'Reading'], ['Hifz', 'Hifz'], ['attn', 'Attention']], S.filter, (k) => { S.filter = k; paintList(true); }, 'd-seg'),
          select, h('label.d-searchbox', ic('search', 15), search)),
        h('div.d-split', h('div.d-master.scroll', listEl), detail));
      scr._move = focusList(listEl, '.d-li', (r) => r.dataset.id, pick);
      return scr;
    }

    function Record(s) {
      const first = MP.first(s);
      const notesEl = h('div.d-notes');
      const Note = (n, fresh) => h('div.d-note', { class: fresh ? 'd-fresh' : '' },
        h('span.d-kind', { class: 'k-' + n.kind.toLowerCase() }, n.kind), h('span.grow', n.text), h('span.d-meta', n.when || 'Earlier'));
      s.notes.forEach((n) => notesEl.append(Note(n)));
      let kind = 'General';
      const noteIn = h('input.input', { placeholder: 'Add a note', 'aria-label': 'New note', onkeydown: (e) => { if (e.key === 'Enter') addNote(); } });
      function addNote() {
        const text = noteIn.value.trim();
        if (!text) { noteIn.focus(); return; }
        const n = { kind, text, when: 'Today' };
        s.notes.unshift(n); notesEl.prepend(Note(n, true)); noteIn.value = '';
      }

      // next action
      let next;
      const c = D.calls.find((x) => x.student === s.id && isUp(x));
      const miss = missedCalls().filter((x) => x.student === s.id);
      if (!s.parent.consent) next = [h('span.d-warn', `Waiting for ${s.parent.name} to accept`), h('button.btn.sm.line', { onclick: () => toast('Invite resent') }, 'Resend invite')];
      else if (c) next = [h('span', `Call ${dayLabel(c.when).toLowerCase() === 'today' ? 'today' : c.when} at ${c.time}`)];
      else if (miss.length) next = [h('span.d-miss', `${plural(miss.length, 'missed call')} · ${miss[0].reason}, ${miss[0].when} ${miss[0].time}`)];
      else next = [h('span.d-meta', 'Nothing booked')];

      const pr = s.att.filter((a) => a === 'p').length, started = s.att.some((a) => a !== 'n');
      const moreBtn = h('button.d-ib', { title: 'More', 'aria-label': 'More', onclick: (e) => Menu(e.currentTarget, [['Change teacher…', () => changeTeacher(s)], ['Resend parent invite', () => toast('Invite resent')]]) }, ic('more', 18));

      const inner = h('div.d-rec',
        h('div.d-rec-h', MP.avatar(s.name, 'lg' + (s.online ? ' on' : '')),
          h('div.grow', h('h2.d-rec-name', s.name), h('div.d-meta', `${klass(s.cls).name} · ${s.track}`)),
          PersonBtn(s), CallBtn(s), moreBtn),
        h('dl.d-props.d-props-rec.stagger',
          Prop('Next', h('span.d-next', next)),
          Prop('Last lesson', h('div', s.last.note), h('div.d-meta', `${s.last.when}${s.last.marks ? ' · ' + plural(s.last.marks, 'mark') : ''}`)),
          Prop('Coming back', s.repeats.length ? h('div.d-words', s.repeats.map((r) => h('div.d-word',
            Crop(s.task.page, r.id, 34), h('span.grow', MP.MISTAKE[r.type].label), h('span.d-meta.d-tnum', MP.ref(r.id)), h('span.d-tnum.d-times', `${r.times}×`))))
            : h('span.d-meta', 'None')),
          Prop('Task', h('span', s.task.label), h('span.d-meta', ` · ${s.task.kind} · p. ${s.task.page} · `), h('span', { class: s.task.due === 'overdue' ? 'd-warn' : 'd-meta' }, s.task.due === 'overdue' ? 'overdue' : 'due ' + s.task.due)),
          Prop('Attendance', started ? h('div.d-attrow',
            h('div.att.d-att', s.att.map((a, i) => h('div.d-attc', { title: `${ATT[a]}${a === 'n' ? '' : s.attMode[i] === 'm' ? ', mosque' : ', app'}` },
              h('i', { class: a === 'p' ? '' : a }, ATT_LETTER[a]), h('span.d-attm', ic(s.attMode[i] === 'm' ? 'mosque' : 'phone', 12))))),
            h('span.d-meta.d-tnum', `${pr}/6`)) : h('span.d-meta', 'No lessons yet')),
          Prop('Parent', h('span.row.gap2', MP.avatar(s.parent.name, 'd-av-s'), h('span', s.parent.name), h('span.d-meta', s.parent.lang),
            s.parent.consent ? h('span.d-meta', `· consent ${s.parent.consent}`) : h('span.d-warn', '· no consent, calls blocked'))),
          Prop('Notes', h('div.d-addnote', noteIn, Seg([['Strength', 'Strength'], ['Weakness', 'Weakness'], ['General', 'General']], kind, (k) => (kind = k), 'd-seg'),
            h('button.btn.sm', { onclick: addNote }, 'Add')), notesEl)));
      return h('div.d-record', h('div.scroll', inner));
    }

    function changeTeacher(s) {
      const first = MP.first(s);
      const TEACHERS = ['Ustadh Bilal Ahmed', 'Ustadha Khadija Omar', 'Ustadh Idris Patel'];
      const confirm = h('button.btn', { disabled: true, onclick: () => { dlg.close(); toast('Sent to admin to confirm'); } }, 'Change');
      const list = h('div.d-pick', TEACHERS.map((t) => h('button.d-li', { 'data-t': t, onclick: () => {
        list.querySelectorAll('.d-li').forEach((x) => x.classList.toggle('sel', x.dataset.t === t)); confirm.disabled = false;
      } }, MP.avatar(t, 'd-av-s'), h('span.grow', t), h('span.d-radio'))));
      const dlg = dialog([
        h('h2.d-dlg-t', `Change ${first}’s teacher`),
        h('p.d-meta', `${first}’s full record stays with ${first}.`),
        list,
        h('div.d-dlg-act', h('button.btn.line', { onclick: () => dlg.close() }, 'Cancel'), confirm)]);
    }

    /* =====================================================================
       3. CLASSES
       ===================================================================== */
    function Classes(o) {
      if (o.nav) S.classOpen = null;
      if (o.open !== undefined) S.classOpen = o.open;
      return S.classOpen ? Roster(klass(S.classOpen)) : ClassList();
    }
    function ClassList() {
      return h('div.d-screen', Toolbar('Classes', String(D.classes.length)),
        h('div.scroll', h('div.d-pad', h('table.d-table.d-click',
          h('thead', h('tr', h('th', 'Class'), h('th', 'Schedule'), h('th', 'Track'), h('th.r', 'Pupils'), h('th.r', 'Attention'), h('th.r', 'Present last'), h('th.d-w32'))),
          h('tbody.stagger', D.classes.map((c) => {
            const ps = pupilsOf(c.id), attn = ps.filter((s) => s.level > 0).length, pres = ps.filter((s) => s.att[s.att.length - 1] === 'p').length;
            return h('tr', { onclick: () => go('classes', { open: c.id, kind: 'forward' }) },
              h('td', h('span.row.gap3', h('span.d-faces', ps.slice(0, 3).map((s) => MP.avatar(s.name, 'd-av-s'))), h('span.b', c.name))),
              h('td.d-meta', c.when), h('td', c.track), h('td.r.d-tnum', String(ps.length)),
              h('td.r.d-tnum', String(attn)), h('td.r.d-tnum', `${pres}/${ps.length}`),
              h('td.r.d-meta', ic('right', 16)));
          }))))));
    }
    function Roster(c) {
      const ps = pupilsOf(c.id), picked = new Set(), cells = {};
      const countEl = h('span.b');
      const headCheck = h('button.d-check', { 'aria-label': 'Select all', onclick: () => { if (picked.size === ps.length) picked.clear(); else ps.forEach((s) => picked.add(s.id)); paint(); } }, ic('check', 14));
      const rows = ps.map((s) => {
        const chk = h('button.d-check', { 'aria-label': 'Select ' + s.name }, ic('check', 14));
        const taskCell = h('td', s.task.label);
        const attCell = h('td', h('div.att.d-att-sm', s.att.map((a) => h('i', { class: a === 'p' ? '' : a }, ATT_LETTER[a]))));
        cells[s.id] = { taskCell, attCell };
        const pres = s.att.filter((a) => a === 'p').length;
        const tr = h('tr', { 'data-id': s.id, onclick: (e) => { if (e.target.closest('.d-namebtn')) return; picked.has(s.id) ? picked.delete(s.id) : picked.add(s.id); paint(); } },
          h('td.d-w40', chk),
          h('td', h('button.d-namebtn', { onclick: () => go('students', { id: s.id }) }, MP.avatar(s.name, 'd-av-s' + (s.online ? ' on' : '')), h('span.b', s.name))),
          taskCell,
          h('td.d-meta.d-clipcell', s.last.when),
          attCell,
          h('td.r.d-tnum', s.att.some((a) => a !== 'n') ? `${pres}/6` : '–'),
          h('td', !s.parent.consent ? h('span.d-warn', 'No consent') : s.attention ? h('span.d-warn', { title: s.attention }, s.attention) : h('span.d-meta', '—')));
        tr._chk = chk;
        return tr;
      });
      function paint() {
        rows.forEach((r) => { const on = picked.has(r.dataset.id); r.classList.toggle('on', on); r._chk.classList.toggle('on', on); });
        headCheck.classList.toggle('on', picked.size === ps.length);
        headCheck.classList.toggle('some', picked.size > 0 && picked.size < ps.length);
        countEl.textContent = `${picked.size} selected`;
        bulk.classList.toggle('show', picked.size > 0);
      }
      const flash = (cell) => { cell.classList.remove('d-flash'); void cell.offsetWidth; cell.classList.add('d-flash'); };
      function setTask() {
        const xs = [...picked].map(MP.student), n = xs.length;
        const inp = h('input.input', { value: xs[0].task.label, 'aria-label': 'Task' });
        const dlg = dialog([
          h('h2.d-dlg-t', `Set task · ${plural(n, 'pupil')}`),
          h('p.d-meta', xs.map(MP.first).join(', ')),
          inp,
          h('div.d-dlg-act', h('button.btn.line', { onclick: () => dlg.close() }, 'Cancel'),
            h('button.btn', { onclick: () => {
              const v = inp.value.trim(); if (!v) return inp.focus();
              xs.forEach((s) => { s.task.label = v; cells[s.id].taskCell.textContent = v; flash(cells[s.id].taskCell); });
              dlg.close(); toast(`Task set for ${plural(n, 'pupil')}`); picked.clear(); paint();
            } }, 'Set task'))]);
        setTimeout(() => inp.select(), 50);
      }
      function markPresent() {
        const xs = [...picked].map(MP.student), ok = xs.filter((s) => s.parent.consent), skip = xs.filter((s) => !s.parent.consent);
        const dlg = dialog([
          h('h2.d-dlg-t', `Mark ${plural(ok.length, 'pupil')} present?`),
          h('p.d-meta', ok.map(MP.first).join(', ') + (skip.length ? ` (skipping ${skip.map(MP.first).join(', ')}: no consent)` : '')),
          h('div.d-dlg-act', h('button.btn.line', { onclick: () => dlg.close() }, 'Cancel'),
            h('button.btn', { disabled: !ok.length, onclick: () => {
              ok.forEach((s) => { setAttendance(s, 'p'); flash(cells[s.id].attCell); });
              dlg.close(); toast(`${plural(ok.length, 'pupil')} marked present`); picked.clear(); paint();
            } }, 'Mark present'))]);
      }
      const bulk = h('div.d-bulk', countEl, h('span.d-bulk-sep'),
        h('button.btn.sm', { onclick: setTask }, 'Set task'),
        h('button.btn.sm', { onclick: markPresent }, 'Mark present'),
        h('button.d-ib', { 'aria-label': 'Clear selection', title: 'Clear  Esc', onclick: () => { picked.clear(); paint(); } }, ic('x', 16)));
      const table = h('table.d-table',
        h('thead', h('tr', h('th.d-w40', headCheck), h('th', 'Pupil'), h('th', 'Task'), h('th', 'Last lesson'), h('th', 'Last 6'), h('th.r', 'Present'), h('th', 'Status'))),
        h('tbody.stagger', rows));
      paint();
      const scr = h('div.d-screen',
        h('header.d-tb', h('div.d-tb-title',
          h('button.d-crumb', { onclick: () => go('classes', { open: null, kind: 'back' }) }, 'Classes'), ic('right', 14), h('h1', c.name), h('span.d-meta', c.when))),
        h('div.scroll', h('div.d-pad', table)), bulk);
      scr._esc = () => { picked.clear(); paint(); };
      return scr;
    }

    function setAttendance(s, v, by) {
      const from = S.register[s.id];
      if (from === v) return false;
      S.register[s.id] = v;
      if (by === 'lesson') return true;
      S.regEdit[s.id] = { from, to: v, at: nowHM() };
      S.regLog.unshift({ id: s.id, from, to: v, at: nowHM() });
      return true;
    }

    /* =====================================================================
       4. CALLS
       ===================================================================== */
    function Calls(o) {
      if (o.tab) S.tab = o.tab;
      const TABS = ['upcoming', 'missed', 'history'];
      const tabHost = h('div.d-tabhost.d-host');
      const seg = h('div.seg.d-seg');
      function paintSeg() {
        seg.replaceChildren(...[['upcoming', 'Upcoming', upcomingAll().length], ['missed', 'Missed', missedCalls().length], ['history', 'History', historyCalls().length]]
          .map(([k, l, n]) => h('button', { class: S.tab === k ? 'on' : '', onclick: () => {
            const a = TABS.indexOf(S.tab), b = TABS.indexOf(k); if (a === b) return;
            S.tab = k; paintSeg(); MP.swap(tabHost, TabView(k), b > a ? 'forward' : 'back');
          } }, l, h('span.d-segn', String(n)))));
      }
      const again = () => { paintSeg(); paintRail(); MP.swap(tabHost, TabView(S.tab), 'fade'); };
      const pupilCell = (s) => h('td', h('span.d-namecell', MP.avatar(s.name, 'd-av-s' + (s.online ? ' on' : '')), h('span.b', s.name)));
      function TabView(k) {
        let body;
        if (k === 'upcoming') {
          const xs = upcomingAll(), nextId = (todayQueue()[0] || {}).id;
          body = xs.length ? h('table.d-table',
            h('thead', h('tr', h('th', 'Day'), h('th', 'Time'), h('th', 'Pupil'), h('th', 'Task'), h('th', 'Status'), h('th'))),
            h('tbody.stagger', xs.map((c) => {
              const s = MP.student(c.student);
              return h('tr', { class: c.id === nextId ? 'd-nextrow' : '' },
                h('td.d-meta', dayLabel(c.when)), h('td.d-tnum.b', c.time), pupilCell(s), h('td.d-meta', s.task.label), h('td', Status(s)),
                h('td.r.d-actions', h('button.d-ib', { title: 'Reschedule', 'aria-label': 'Reschedule', onclick: () => reschedule(c, again) }, ic('calendar', 16)), CallBtn(s, 'sm')));
            }))) : Empty('Nothing booked');
        } else if (k === 'missed') {
          const xs = missedCalls();
          body = xs.length ? h('table.d-table',
            h('thead', h('tr', h('th', 'Day'), h('th', 'Time'), h('th', 'Pupil'), h('th', 'Reason'), h('th'))),
            h('tbody.stagger', xs.map((c) => {
              const s = MP.student(c.student);
              return h('tr', h('td.d-meta', dayLabel(c.when)), h('td.d-tnum.b', c.time), pupilCell(s), h('td.d-miss', c.reason), h('td.r', CallBtn(s, 'sm', 'Call back')));
            }))) : Empty('No missed calls');
        } else {
          const xs = historyCalls();
          body = xs.length ? h('table.d-table',
            h('thead', h('tr', h('th', 'Day'), h('th', 'Time'), h('th', 'Pupil'), h('th.r', 'Length'), h('th', 'Lesson'), h('th', 'Parent'), h('th', 'Outcome'))),
            h('tbody.stagger', xs.map((c) => {
              const s = MP.student(c.student);
              return h('tr', h('td.d-meta', dayLabel(c.when)), h('td.d-tnum', c.time), pupilCell(s), h('td.r.d-tnum', c.dur || '—'), h('td', c.note || '—'),
                h('td', c.listened ? h('span.row.gap1', ic('ear', 14), 'Listened') : h('span.d-meta', '—')),
                h('td', c.status === 'dropped' ? h('span.d-miss', c.reason) : h('span.d-meta', 'Completed')));
            }))) : Empty('No calls yet');
        }
        return h('div.d-tabview', h('div.scroll', h('div.d-pad', body)));
      }
      paintSeg();
      MP.swap(tabHost, TabView(S.tab), 'fade');
      return h('div.d-screen', Toolbar('Calls', DATE, seg), tabHost);
    }
    function reschedule(c, done) {
      const s = MP.student(c.student), first = MP.first(s);
      let day = c.when, time = c.time;
      const ok = h('button.btn', 'Move');
      const paintOk = () => { ok.disabled = day === c.when && time === c.time; };
      const timesEl = h('div.d-timegrid');
      const paintTimes = () => timesEl.replaceChildren(...['16:30', '17:00', '17:30', '18:00', '18:30', '19:00', '19:30', '20:00']
        .map((t) => h('button.d-slot', { class: t === time ? 'on' : '', onclick: () => { time = t; paintTimes(); paintOk(); } }, t)));
      paintTimes(); paintOk();
      ok.onclick = () => { c.when = day; c.time = time; dlg.close(); done(); toast(`Moved to ${day === 'Today' ? 'today' : day} ${time}`); };
      const dlg = dialog([
        h('h2.d-dlg-t', `Reschedule ${first}`),
        Seg([['Today', 'Today'], ['Tomorrow', 'Tomorrow'], ['Sun', 'Sun'], ['Mon', 'Mon']], day, (k) => { day = k; paintOk(); }, 'd-seg d-segfull'),
        timesEl,
        h('div.d-dlg-act', h('button.btn.line', { onclick: () => dlg.close() }, 'Cancel'), ok)]);
    }

    /* =====================================================================
       5. REGISTER
       ===================================================================== */
    function Register() {
      const logEl = h('div.d-log');
      const paintLog = () => logEl.replaceChildren(...(S.regLog.length ? S.regLog.map((e, i) => h('div.d-logrow', { class: i === 0 ? 'd-fresh' : '' },
        h('span.d-tnum.d-meta', e.at), h('span.grow', h('span.b', MP.first(MP.student(e.id))), ` ${ATT[e.from]} → ${ATT[e.to]}`))) : [Empty('No changes')]));
      function ClassBlock(c) {
        const ps = pupilsOf(c.id);
        const conf = h('div');
        const paintConf = () => conf.replaceChildren(S.regDone[c.id]
          ? h('span.d-done.d-fresh', ic('check', 14), 'Confirmed ' + S.regDone[c.id])
          : h('button.btn.sm', { onclick: () => { S.regDone[c.id] = nowHM(); paintConf(); toast(`${c.name} confirmed`); } }, 'Confirm'));
        paintConf();
        const row = (s) => {
          const v = S.register[s.id];
          const trace = h('span.d-trace');
          const paintTrace = (fresh) => {
            const e = S.regEdit[s.id];
            trace.className = 'd-trace' + (e ? ' edited' : '') + (fresh ? ' d-fresh' : '');
            trace.textContent = e ? `Changed by you just now · was ${ATT[e.from]}` : S.regSrc[s.id];
          };
          paintTrace(false);
          if (v === 'n') return h('div.d-row', MP.avatar(s.name, 'd-av-s'), h('span.d-w160.b', s.name), h('span.grow.d-meta', 'No consent yet'));
          return h('div.d-row', MP.avatar(s.name, 'd-av-s'), h('span.d-w160.b.clip', s.name), h('span.grow', trace),
            Seg([['p', 'Present'], ['l', 'Late'], ['a', 'Absent']], v, (k) => { if (setAttendance(s, k)) { paintTrace(true); paintLog(); if (S.regDone[c.id]) { delete S.regDone[c.id]; paintConf(); } } }, 'd-seg d-aseg'));
        };
        return h('section.d-sec', h('div.d-sec-h', h('h2.d-label', c.name), h('span.d-meta.grow', c.when.split(' · ')[1] || ''), conf),
          h('div.d-rows.stagger', ps.map(row)));
      }
      paintLog();
      return h('div.d-screen', Toolbar('Register', DATE),
        h('div.scroll', h('div.d-regwrap', h('div.d-col', D.classes.map(ClassBlock)), Section('Changes', null, logEl))));
    }

    /* =====================================================================
       6. UPDATES
       ===================================================================== */
    const simpleIcon = (t) => /^Came/.test(t) ? 'check' : /^(Read|Recited)/.test(t) ? 'book' : /words? to go over/.test(t) ? 'flag' : /^Next/.test(t) ? 'calendar' : 'text';
    function Updates(o) {
      if (o.id) S.upd = o.id;
      if (!D.updates.find((u) => u.id === S.upd)) S.upd = (drafts()[0] || D.updates[0] || {}).id;
      const listEl = h('div.d-list');
      const detail = h('div.d-detail.d-host');
      const Row = (u) => {
        const s = MP.student(u.student);
        return h('button.d-li.d-mail', { class: u.id === S.upd ? 'sel' : '', 'data-id': u.id, onclick: () => pick(u.id) },
          h('div.d-mail-h', h('span.b.clip', s.parent.name), h('span.d-meta', u.status === 'draft' ? (u.made || 'Today') : u.when || '')),
          h('div.d-meta.d-clip2', u.text));
      };
      function paintList(anim) {
        const dr = drafts(), sent = D.updates.filter((u) => u.status !== 'draft');
        listEl.replaceChildren(
          h('div.d-group', 'Drafts', h('span', String(dr.length))),
          dr.length ? h('div', { class: anim ? 'stagger' : '' }, dr.map(Row)) : Empty('Nothing to approve'),
          h('div.d-group', 'Sent'),
          sent.length ? h('div', { class: anim ? 'stagger' : '' }, sent.map(Row)) : Empty('Nothing sent'));
      }
      function pick(id) {
        if (id === S.upd) return;
        S.upd = id;
        listEl.querySelectorAll('.d-li').forEach((r) => r.classList.toggle('sel', r.dataset.id === id));
        MP.swap(detail, Preview(D.updates.find((u) => u.id === id)), 'fade');
      }
      function Preview(u) {
        if (!u) return h('div.d-record', Empty('No updates'));
        const s = MP.student(u.student), draft = u.status === 'draft';
        let editing = false;
        const body = h('div.d-msgbody');
        const paintBody = () => {
          body.replaceChildren(editing
            ? h('textarea.input.d-textarea', { 'aria-label': 'Message' }, u.text)
            : S.updMode === 'simple'
              ? h('div.d-simple.stagger', u.simple.map((t) => h('div.d-sline', h('span.d-sicon', ic(simpleIcon(t), 24)), h('span', t))))
              : h('p.d-msgtext.d-fresh', u.text));
          if (editing) setTimeout(() => body.firstChild.focus(), 30);
        };
        const tools = h('div.d-tb-right');
        const approveBtn = h('button.btn.sm', { title: 'Approve and send  ⌘↵', onclick: (e) => approve(u, e.currentTarget) }, 'Approve');
        const paintTools = () => tools.replaceChildren(...(editing
          ? [h('button.btn.sm.line', { onclick: () => { editing = false; paintBody(); paintTools(); } }, 'Cancel'),
            h('button.btn.sm', { onclick: () => { const v = body.firstChild.value.trim(); if (v) { u.text = v; u.edited = true; } editing = false; paintBody(); paintTools(); paintList(false); } }, 'Save')]
          : [Seg([['full', 'Full'], ['simple', 'Simple']], S.updMode, (k) => { S.updMode = k; paintBody(); }, 'd-seg'),
            draft ? h('button.btn.sm.line', { onclick: () => { editing = true; S.updMode = 'full'; paintBody(); paintTools(); } }, 'Edit') : null,
            draft ? approveBtn : h('span.d-done', ic('check', 14), `Sent ${u.when || ''}`)]));
        paintBody(); paintTools();
        const node = h('div.d-record',
          h('header.d-tb.d-tb-sub', h('div.d-tb-title', h('span.b', s.parent.name), h('span.d-meta', `${s.name} · ${u.lang}${u.edited ? ' · edited' : ''}`)), tools),
          h('div.scroll', h('div.d-msg', h('div.d-msgfrom', MP.avatar(D.teacher.name, 'd-av-s'), h('span.b', D.teacher.name), h('span.d-meta', D.org)), body)));
        node._approve = () => draft && !approveBtn.disabled && approve(u, approveBtn);
        return node;
      }
      function approve(u, btn) {
        btn.disabled = true;
        const s = MP.student(u.student);
        const row = listEl.querySelector(`.d-li[data-id="${u.id}"]`);
        if (row) row.classList.add('d-leave');
        setTimeout(() => {
          u.status = 'sent'; u.when = 'just now';
          paintList(false);
          const nr = listEl.querySelector(`.d-li[data-id="${u.id}"]`); if (nr) nr.classList.add('d-fresh');
          MP.swap(detail, Preview(u), 'fade');
          paintRail();
        }, 260);
        toast(`Sent to ${s.parent.name}`);
      }
      paintList(true);
      MP.swap(detail, Preview(D.updates.find((u) => u.id === S.upd)), 'fade');
      const scr = h('div.d-screen', Toolbar('Updates', drafts().length ? `${drafts().length} to approve` : null),
        h('div.d-split', h('div.d-master.scroll', listEl), detail));
      scr._move = focusList(listEl, '.d-li', (r) => r.dataset.id, pick);
      scr._approve = () => { const p = [...detail.children].filter((c) => !c.classList.contains('exit')).pop(); if (p && p._approve) p._approve(); };
      return scr;
    }

    const SCREENS = { today: Today, students: Students, classes: Classes, calls: Calls, register: Register, updates: Updates };

    /* =====================================================================
       LIVE LESSON
       ===================================================================== */
    function startLesson(id, mode) {
      const s = MP.student(id);
      if (mode === 'call' && !s.parent.consent) { toast('No parent consent yet'); return; }
      if (S.inLesson || MP.lesson.active || MP.lesson.ringing) { toast('Already on a call'); return; }
      S.inLesson = true; S.min = false; S.callee = id;
      app.classList.add('d-in-lesson');
      const L = { s, mode, online: mode === 'call', marks: [], from: s.task.from, to: s.task.to, fromPage: s.task.page, toPage: s.task.page,
        hidden: false, parent: false, parentEver: false, start: 0, pick: null, muted: false, ended: false };
      layer.classList.add('on');
      if (L.online) Ringing(L); else Teach(L);
    }
    function endLayer() {
      [...layer.children].forEach((c) => {
        if (!c.classList.contains('scr') || c.classList.contains('exit')) return;
        c.classList.add('exit'); if (c._cleanup) c._cleanup(); setTimeout(() => c.remove(), 220);
      });
      layer.classList.remove('on', 'min'); app.classList.remove('d-in-lesson');
      S.inLesson = false; S.min = false; S.live = null;
    }

    function Ringing(L) {
      const s = L.s;
      const offs = [];
      const off = () => { offs.forEach((f) => f()); offs.length = 0; };
      const cancel = () => { off(); MP.bus.emit('call.decline', { by: 'teacher', student: s.id }); endLayer(); toast('Call cancelled'); };
      const node = h('div.d-ring',
        h('div.d-ring-av', h('span.d-pulse'), MP.avatar(s.name, 'xl')),
        h('h1.d-ring-name', s.name),
        h('div.d-meta', 'Calling…'),
        h('button.btn.danger.d-ring-cancel', { onclick: cancel }, 'Cancel'));
      node._cleanup = off;
      offs.push(MP.bus.on('call.answer', () => { off(); Teach(L); }));
      offs.push(MP.bus.on('call.decline', (p) => {
        if (p && p.by === 'teacher') return;
        off();
        D.calls.push({ id: MP.uid(), student: s.id, when: 'Today', time: nowHM(), status: 'missed', reason: 'Declined' });
        endLayer(); paintRail(); refresh();
        toast(`${MP.first(s)} declined`);
      }));
      MP.swap(layer, node, 'fade');
      MP.bus.emit('call.ring', { student: s.id });
    }

    function Teach(L) {
      const s = L.s, first = MP.first(s);
      const repIds = new Set(s.repeats.map((r) => r.id));
      const pastIds = s.repeats.map((r) => r.id).concat(s.past);
      const emit = (ev, p) => { if (L.online && !L.ended) MP.bus.emit(ev, p); };
      let firstTurn = true, pop = null, popWord = null, showPast = true, bubble = null;
      L.start = Date.now();

      const node = h('div.d-lesson');
      const qp = MP.QuranPage({ page: s.task.page, tappable: true, onWord, onTurn });
      qp.range(L.from, L.to); qp.past(pastIds);

      /* top strip */
      const titleEl = h('span.b.clip', ' ');
      const pageNo = h('span.d-meta.d-tnum', ' ');
      const pickHint = h('div.d-pickhint', h('span'), kbd('Esc'));
      const hiddenChip = h('span.d-hidechip', ic('eyeOff', 14), `Hidden for ${first}`);
      const strip = h('header.d-strip',
        h('div.row.gap2', h('button.btn.line.sm.d-backbtn', { onclick: minimise, title: 'Back to workspace — the call keeps running' }, ic('left', 15), 'Workspace'),
          L.online ? null : h('span.d-tag', 'In person')),
        h('div.d-strip-mid',
          h('button.d-ib', { title: 'Next page  ←', 'aria-label': 'Next page', onclick: () => qp.next() }, ic('left', 18)),
          h('div.d-strip-title', h('div.d-title-in', titleEl, pageNo), pickHint),
          h('button.d-ib', { title: 'Previous page  →', 'aria-label': 'Previous page', onclick: () => qp.prev() }, ic('right', 18))),
        h('div.row.gap2.d-strip-end', hiddenChip, h('button.btn.sm.danger', { onclick: wrapUp }, L.online ? 'End call' : 'End')));
      const pageArea = h('div.d-pagearea', qp.el);

      /* the call */
      const timerEls = [];
      const timerText = () => { const t = Math.floor((Date.now() - L.start) / 1000); return pad2(Math.floor(t / 60)) + ':' + pad2(t % 60); };
      const Timer = () => { const e = h('span.d-tnum.d-meta', timerText()); timerEls.push(e); return e; };
      const tick = setInterval(() => timerEls.forEach((e) => (e.textContent = timerText())), 1000);
      const muteBtns = [];
      function setMuted(v) {
        L.muted = v;
        muteBtns.forEach((b) => { b.replaceChildren(ic(v ? 'micOff' : 'mic', b._sz)); b.classList.toggle('d-off', v); b.setAttribute('aria-pressed', String(v)); b.title = v ? 'Unmute' : 'Mute'; if (b._lab) b._lab.textContent = v ? 'Muted' : 'Mute'; });
      }
      const MuteBtn = (cls, sz, lab) => { const b = h('button.' + cls, { 'aria-label': 'Mute', onclick: (e) => { e.stopPropagation(); setMuted(!L.muted); } }); b._sz = sz; b._lab = lab; muteBtns.push(b); return b; };
      const Wave = () => h('div.wave.d-wave', h('i'), h('i'), h('i'), h('i'));
      let callSec, conn = null;
      const parentChip = h('div.d-parentchip', ic('ear', 14), `${s.parent.name} listening`);
      if (L.online) {
        const tile = h('div.vtile.d-tile', h('div.face', MP.avatar(D.teacher.name)), h('div.who', 'You'), h('div.d-camoff', ic('videoOff', 20), 'Camera off'));
        conn = h('span.d-conn', h('i'), h('span', 'Connecting…'));
        setTimeout(() => { if (!L.ended) { conn.classList.add('ok'); conn.lastChild.textContent = 'Connected'; } }, 900);
        let camOff = false;
        const camLab = h('span', 'Camera');
        const camBtn = h('button.d-ctlb', { 'aria-label': 'Camera', onclick: () => { camOff = !camOff; camBtn.replaceChildren(ic(camOff ? 'videoOff' : 'video', 20)); camBtn.classList.toggle('d-off', camOff); camLab.textContent = camOff ? 'Camera off' : 'Camera'; tile.classList.toggle('off', camOff); } }, ic('video', 20));
        const muteLab = h('span', 'Mute');
        callSec = h('section.d-call',
          tile,
          h('div.d-who', MP.avatar(s.name, 'd-av-m on'), h('div.grow.d-two', h('span.b.clip', s.name), h('span.row.gap2', conn, Timer())), Wave()),
          parentChip,
          h('div.d-ctls',
            h('div.d-ctl', MuteBtn('d-ctlb', 20, muteLab), muteLab),
            h('div.d-ctl', camBtn, camLab),
            h('div.d-ctl', h('button.d-ctlb.d-end', { 'aria-label': 'End call', onclick: wrapUp }, ic('phoneOff', 20)), h('span', 'End'))));
      } else {
        callSec = h('section.d-call.d-inperson', h('div.d-who', MP.avatar(s.name, 'd-av-m'), h('div.grow.d-two', h('span.b', s.name), h('span.d-meta', 'In person · ', Timer()))));
      }

      /* range */
      const rangeEl = h('div.d-range');
      const RangeEnd = (label, key, id, pg, tone) => h('div.d-rend', { class: L.pick === key ? 'picking' : '' },
        h('span.d-rbar', { class: tone }),
        h('span.d-w40.d-meta', label),
        h('span.grow.b', L.pick === key ? 'Pick a word' : MP.ref(id)),
        L.pick !== key ? Crop(pg, id, 22) : null,
        h('button.btn.sm.line', { onclick: () => startPick(key) }, L.pick === key ? 'Cancel' : 'Set'));
      const paintRange = () => rangeEl.replaceChildren(RangeEnd('Start', 'from', L.from, L.fromPage, 'pine'), RangeEnd('End', 'to', L.to, L.toPage, 'gold'));
      function startPick(key) {
        closePop();
        L.pick = L.pick === key ? null : key;
        node.classList.toggle('d-picking', !!L.pick);
        pickHint.firstChild.textContent = L.pick === 'from' ? 'Click the first word' : 'Click the last word';
        paintRange();
      }
      function setRange(w) {
        if (L.pick === 'from') { L.from = w.id; L.fromPage = qp.page; } else { L.to = w.id; L.toPage = qp.page; }
        if (MP.cmp(L.from, L.to) > 0) { [L.from, L.to] = [L.to, L.from]; [L.fromPage, L.toPage] = [L.toPage, L.fromPage]; }
        qp.range(L.from, L.to);
        emit('range.set', { from_word: L.from, to_word: L.to });
        L.pick = null; node.classList.remove('d-picking'); paintRange();
      }

      /* hide page (hifz only; the teacher keeps seeing it) */
      const sw = h('button.d-switch', { role: 'switch', 'aria-checked': 'false', 'aria-label': `Hide page from ${first}`, onclick: () => {
        L.hidden = !L.hidden; sw.classList.toggle('on', L.hidden); sw.setAttribute('aria-checked', String(L.hidden));
        hiddenChip.classList.toggle('show', L.hidden);
        emit('text.hidden', { hidden: L.hidden });
      } }, h('span'));

      /* marks */
      const marksEl = h('div.d-marks');
      const marksCount = h('span.d-meta.d-tnum');
      function paintMarks(fresh) {
        marksCount.textContent = L.marks.length ? String(L.marks.length) : '';
        marksEl.replaceChildren(...(L.marks.length ? L.marks.slice().reverse().map((m, i) => h('div.d-mrow', { class: fresh && i === 0 ? 'd-fresh' : '' },
          Crop(m.page, m.word_id, 24),
          h('span.grow', MP.MISTAKE[m.type].label, repIds.has(m.word_id) ? h('span.d-meta', ' · again') : null),
          h('button.d-ib', { 'aria-label': 'Undo mark', title: 'Undo', onclick: () => removeMark(m) }, ic('undo', 15))))
          : [Empty('None yet')]));
      }
      function addMark(w, type) {
        const m = { id: MP.uid(), word_id: w.id, type, page: qp.page };
        L.marks.push(m);
        qp.mark(w.id, { rep: repIds.has(w.id) });
        emit('mark.add', { id: m.id, word_id: m.word_id, type: m.type });
        paintMarks(true);
      }
      function removeMark(m) {
        L.marks = L.marks.filter((x) => x.id !== m.id);
        if (!L.marks.some((x) => x.word_id === m.word_id)) qp.unmark(m.word_id);
        emit('mark.remove', { id: m.id });
        paintMarks(false);
      }

      /* coming back */
      const pastSw = h('button.d-switch.d-switch-s.on', { role: 'switch', 'aria-checked': 'true', 'aria-label': 'Show on page', title: 'Show on page', onclick: () => {
        showPast = !showPast; pastSw.classList.toggle('on', showPast); pastSw.setAttribute('aria-checked', String(showPast)); qp.past(showPast ? pastIds : []);
      } }, h('span'));
      const backSec = h('section.d-psec',
        h('div.d-sec-h', h('h3.d-label', 'Coming back'), pastIds.length ? pastSw : null),
        s.repeats.length ? h('div.d-marks', s.repeats.map((r) => h('div.d-mrow',
          Crop(s.task.page, r.id, 24), h('span.grow', MP.MISTAKE[r.type].label), h('span.d-meta.d-tnum', `${r.times}×`))))
          : Empty('None'));

      paintRange(); paintMarks(false); if (L.online) setMuted(false);
      const pane = h('aside.d-pane', callSec,
        h('div.scroll', h('div.d-pane-in',
          h('section.d-psec', h('div.d-sec-h', h('h3.d-label', 'Range'), h('span.d-meta.clip', s.task.label)), rangeEl),
          L.online && s.track === 'Hifz' ? h('section.d-psec.d-hiderow', h('span.grow.b', `Hide page from ${first}`), sw) : null,
          h('section.d-psec', h('div.d-sec-h', h('h3.d-label', 'Marks'), marksCount), marksEl),
          backSec)));
      node.append(strip, pageArea, pane);

      /* the page */
      function onTurn(n) {
        closePop();
        pageNo.textContent = 'p. ' + n;
        MP.pageTitle(n).then((t) => { if (qp.page === n) titleEl.textContent = t; });
        emit('page.goto', { page: n });
        if (firstTurn) { emit('range.set', { from_word: L.from, to_word: L.to }); firstTurn = false; if (Q.get('demo')) demo(); }
      }
      function onWord(w, el) {
        if (L.pick) { setRange(w); return; }
        const m = L.marks.find((x) => x.word_id === w.id);
        if (m) { closePop(); removeMark(m); return; }
        if (popWord === el) { closePop(); return; }
        openPop(w, el);
      }
      function openPop(w, el) {
        closePop();
        el.classList.add('sel'); popWord = el;
        pop = h('div.d-pop', { role: 'menu', 'aria-label': 'Mark word' },
          h('div.d-pop-h', Crop(qp.page, w.id, 20), h('span.grow.d-meta.d-tnum', MP.ref(w.id))),
          Object.keys(MP.MISTAKE).map((k, i) => h('button.d-menu-item', { role: 'menuitem', onclick: () => { addMark(w, k); closePop(); } },
            h('span.d-pop-ic', ic(MP.MISTAKE[k].icon, 15)), h('span.grow', MP.MISTAKE[k].label), kbd(String(i + 1)))));
        node.append(pop);
        const nr = node.getBoundingClientRect(), sc = nr.width / node.offsetWidth || 1, r = el.getBoundingClientRect();
        const wx = (r.left - nr.left) / sc, wy = (r.top - nr.top) / sc, ww = r.width / sc, wh = r.height / sc;
        const pw = pop.offsetWidth, ph = pop.offsetHeight, H = node.offsetHeight, W = node.offsetWidth - 320;
        const left = clamp(wx + ww / 2 - pw / 2, 12, W - pw - 12);
        let top = wy + wh + 8, below = true;
        if (top + ph > H - 12) { top = wy - ph - 8; below = false; }
        top = clamp(top, 12, H - ph - 12);
        pop.style.left = left + 'px'; pop.style.top = top + 'px';
        pop.style.transformOrigin = `${clamp(wx + ww / 2 - left, 0, pw)}px ${below ? 0 : ph}px`;
        pop.querySelector('.d-menu-item').focus({ preventScroll: true });
      }
      function closePop() {
        if (pop) { const p = pop; p.classList.add('out'); setTimeout(() => p.remove(), 150); pop = null; }
        if (popWord) { popWord.classList.remove('sel'); popWord = null; }
      }
      node.addEventListener('pointerdown', (e) => { if (pop && !pop.contains(e.target) && !e.target.closest('.qw')) closePop(); });

      /* minimise to a bubble and back */
      function minimise() {
        if (S.min) return;
        closePop(); if (L.pick) startPick(L.pick);
        S.min = true;
        layer.classList.add('min');
        app.classList.remove('d-in-lesson');
        bubble = h('div.d-bubble', { role: 'button', tabindex: '0', title: 'Back to lesson', onclick: restore, onkeydown: (e) => { if (e.key === 'Enter') restore(); } },
          MP.avatar(s.name, 'd-av-m' + (L.online ? ' on' : '')),
          h('div.d-two', h('span.b', first), L.online ? Timer() : h('span.d-meta', 'In person')),
          L.online ? Wave() : null,
          L.online ? MuteBtn('d-ib.d-bmute', 16) : null,
          h('button.d-ib', { 'aria-label': 'Back to lesson', title: 'Back to lesson', onclick: (e) => { e.stopPropagation(); restore(); } }, ic('right', 16)));
        if (L.online) setMuted(L.muted);
        app.append(bubble);
        refresh();
      }
      function restore() {
        if (!S.min) return;
        S.min = false;
        layer.classList.remove('min');
        app.classList.add('d-in-lesson');
        closeMenu();
        dropBubble();
      }
      function dropBubble() {
        if (!bubble) return;
        const b = bubble; bubble = null;
        timerEls.splice(0, timerEls.length, ...timerEls.filter((t) => !b.contains(t)));
        muteBtns.splice(0, muteBtns.length, ...muteBtns.filter((x) => !b.contains(x)));
        b.classList.add('out'); setTimeout(() => b.remove(), 220);
      }

      const onKey = (e) => {
        if (!node.isConnected || node.classList.contains('exit') || S.min) return;
        if (host.querySelector('.dialog:not(.out)')) return;
        const t = e.target; if (t && /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName)) return;
        if (e.key === 'ArrowLeft') { e.preventDefault(); qp.next(); }
        else if (e.key === 'ArrowRight') { e.preventDefault(); qp.prev(); }
        else if (e.key === 'Escape') { if (pop) closePop(); else if (L.pick) startPick(L.pick); }
        else if (pop && /^[1-5]$/.test(e.key)) { e.preventDefault(); pop.querySelectorAll('.d-menu-item')[+e.key - 1].click(); }
        else if (!pop && (e.key === 'm' || e.key === 'M') && L.online) setMuted(!L.muted);
      };
      document.addEventListener('keydown', onKey);
      const offs = [MP.bus.on('parent.listening', (p) => { L.parent = !!(p && p.on); if (L.parent) L.parentEver = true; parentChip.classList.toggle('show', L.parent); })];
      if (L.online) offs.push(MP.bus.on('session.end', (p) => {
        if (L.ending) return;
        L.ended = true;
        if (conn) { conn.classList.remove('ok'); conn.classList.add('gone'); conn.lastChild.textContent = `${first} left`; }
        if (S.min) restore();
        toast(`${first} left the call`);
      }));
      if (MP.lesson.parent) { L.parent = L.parentEver = true; parentChip.classList.add('show'); }
      node._cleanup = () => { offs.forEach((f) => f()); clearInterval(tick); document.removeEventListener('keydown', onKey); closePop(); dropBubble(); };
      S.live = { minimise, restore, L };

      /* prototype-only: ?demo=marks|pop|wrap|parent|min stages a state for screenshots */
      function demo() {
        const d = Q.get('demo');
        setTimeout(() => {
          const ws = qp.data.words;
          if (d !== 'parent') { addMark(ws[14], 'pronunciation'); if (s.repeats[0]) addMark(qp.data.byId[s.repeats[0].id], s.repeats[0].type); }
          if (d === 'pop') { const el = node.querySelector(`.qw[data-id="${ws[40].id}"]`); if (el) openPop(ws[40], el); }
          if (d === 'wrap') wrapUp();
          if (d === 'parent') MP.bus.emit('parent.listening', { on: true });
          if (d === 'min') { minimise(); go(Q.get('then') || 'today', { kind: 'fade' }); }
        }, 500);
      }

      function wrapUp() {
        closePop();
        if (host.querySelector('.dialog:not(.out)')) return;
        if (S.min) restore();
        const mins = Math.max(1, Math.round((Date.now() - L.start) / 60000));
        const n = L.marks.length;
        let grade = 'done', dirty = false;
        const nextIn = h('input.input', { 'aria-label': 'Next task', oninput: () => (dirty = true) });
        const noteIn = h('textarea.input.d-textarea', { placeholder: 'Note (optional)', 'aria-label': 'Note' });
        const fillNext = () => {
          if (dirty) return;
          if (grade === 'repeat') { nextIn.value = s.task.label; return; }
          MP.surahName(surahOf(L.to) + 1).then((nm) => { if (!dirty && grade === 'done') nextIn.value = `${nm} · ayah 1–10`; });
        };
        const summary = h('p.d-meta', ' ');
        MP.surahName(surahOf(L.from)).then((nm) => {
          summary.textContent = `${nm} ${ayahOf(L.from)}–${ayahOf(L.to)} · ${n ? plural(n, 'mark') : 'no marks'} · ${mins} min`;
        });
        fillNext();
        const dlg = dialog([
          h('h2.d-dlg-t', `Wrap up · ${first}`),
          summary,
          h('label.d-field', h('span.d-label', 'Task'), Seg([['done', 'Done'], ['repeat', 'Repeat']], grade, (k) => { grade = k; fillNext(); }, 'd-seg')),
          h('label.d-field', h('span.d-label', 'Next task'), nextIn),
          noteIn,
          h('div.d-dlg-act', h('button.btn.line', { onclick: () => dlg.close() }, 'Cancel'),
            h('button.btn', { onclick: () => { dlg.close(); finish(grade, nextIn.value.trim() || s.task.label, noteIn.value.trim(), mins); } }, 'Finish'))]);
      }

      async function finish(grade, next, note, mins) {
        const n = L.marks.length;
        const surah = await MP.surahName(surahOf(L.from));
        const a = ayahOf(L.from), b = ayahOf(L.to);
        const verb = s.track === 'Hifz' ? 'recited' : 'read';
        const kinds = [...new Set(L.marks.map((m) => MP.MISTAKE[m.type].label.toLowerCase()))];
        L.ending = true;
        if (L.online && !L.ended) MP.bus.emit('session.end', {});
        s.last = { when: 'Today · ' + (L.online ? 'call' : 'mosque'), note: note || `${verb === 'read' ? 'Read' : 'Recited'} ${surah} ${a}–${b}.`, marks: n };
        if (note) s.notes.unshift({ kind: 'General', text: note, when: 'Today' });
        if (grade === 'done') s.task.label = next;
        setAttendance(s, 'p', 'lesson');
        S.regSrc[s.id] = L.online ? 'Today’s call' : 'Today’s lesson';
        if (L.online) {
          const c = D.calls.find((x) => x.student === s.id && x.when === 'Today' && isUp(x));
          const entry = { status: 'done', dur: mins + ' min', note: `${surah} ${a}–${b} · ${n ? plural(n, 'mark') : 'clean'}`, listened: L.parentEver };
          if (c) Object.assign(c, entry); else D.calls.push(Object.assign({ id: MP.uid(), student: s.id, when: 'Today', time: nowHM() }, entry));
          D.calls.filter((x) => x.student === s.id && x.status === 'missed').forEach((x) => (x.status = 'returned'));
        }
        D.updates.unshift({ id: 'u' + MP.uid(), student: s.id, status: 'draft', lang: 'English', made: nowHM(),
          text: `${first} ${verb} ${surah}, ayahs ${a}–${b}, today${s.track === 'Hifz' ? ' from memory' : ''}. ` +
            (n ? `${plural(n, 'word')} to go over (${kinds.join(', ')}). ` : 'No words to go over. ') +
            `${grade === 'repeat' ? 'We will go over this part again' : 'Next lesson: ' + next}. Please listen to ${first} ${verb === 'read' ? 'read' : 'recite'} once before the next lesson.`,
          simple: ['Came to the lesson', `${verb === 'read' ? 'Read' : 'Recited'} ${surah} ${a}–${b}`, n ? `${plural(n, 'word')} to go over` : 'No words to go over', grade === 'repeat' ? 'Next: the same part again' : 'Next: ' + next] });
        endLayer();
        go('today', { kind: 'fade' });
        toast('Register filled · update drafted');
      }

      MP.swap(layer, node, 'fade');
    }

    /* ---------- start ---------- */
    const d = Q.get('d');
    if (d === 'lesson' || d === 'inperson') { go('today'); startLesson(Q.get('s') || 'ahmed', d === 'lesson' ? 'call' : 'person'); }
    else if (NAV_KEYS.includes(d)) {
      go(d, { id: Q.get('s') || undefined, tab: Q.get('tab') || undefined, open: Q.get('open') || undefined });
      if (Q.get('dlg') === 'change') changeTeacher(MP.student(S.sel));
    } else go('today');
  };
})();
