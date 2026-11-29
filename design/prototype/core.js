/* Madrasa Platform prototype — shared core.
   Exposes window.MP: helpers, icons, made-up data, the Quran page component,
   and a tiny event bus that stands in for the realtime channel in docs/05.
   Quran pages, word positions and translations are read from the licensed
   files in app/assets/quran. Nothing here types or generates Quran text. */
(function () {
  const MP = (window.MP = {});
  MP.ASSETS = '../../app/assets/quran/';

  /* ---------- tiny DOM helper ---------- */
  MP.h = function (tag, attrs, ...kids) {
    const parts = tag.split('.');
    const el = document.createElement(parts[0] || 'div');
    if (parts.length > 1) el.className = parts.slice(1).join(' ');
    if (attrs && (attrs.nodeType || typeof attrs !== 'object' || Array.isArray(attrs))) { kids.unshift(attrs); attrs = null; }
    for (const k in attrs || {}) {
      const v = attrs[k];
      if (v == null || v === false) continue;
      if (k === 'class') el.className += ' ' + v;
      else if (k === 'style') el.style.cssText = v;
      else if (k === 'html') el.innerHTML = v;
      else if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
      else el.setAttribute(k, v);
    }
    const add = (c) => { if (c == null || c === false) return; if (Array.isArray(c)) c.forEach(add); else el.append(c.nodeType ? c : document.createTextNode(c)); };
    kids.forEach(add);
    return el;
  };
  const h = MP.h;

  /* ---------- icons (simple line set, 24px grid) ---------- */
  const I = {
    home: 'M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-4v-6h-6v6H5a1 1 0 0 1-1-1z',
    book: 'M4 5a2 2 0 0 1 2-2h5v17H6a2 2 0 0 0-2 2zM20 5a2 2 0 0 0-2-2h-5v17h5a2 2 0 0 1 2 2z',
    users: 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20a6.5 6.5 0 0 1 13 0M16 4.3a3.5 3.5 0 0 1 0 6.4M18 14.3a6.5 6.5 0 0 1 3.5 5.7',
    user: 'M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4.5 21a7.5 7.5 0 0 1 15 0',
    grid: 'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
    phone: 'M6.5 3h3l1.5 4.5-2 1.5a12 12 0 0 0 6 6l1.5-2 4.5 1.5v3a2 2 0 0 1-2 2A16 16 0 0 1 4.5 5a2 2 0 0 1 2-2z',
    phoneOff: 'M4 12c5-4.5 11-4.5 16 0l-1.6 2.6-3.4-1.2v-2.2a9 9 0 0 0-6 0v2.2l-3.4 1.2z',
    mic: 'M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4',
    micOff: 'M9 9v2a3 3 0 0 0 4.6 2.5M15 10.5V6a3 3 0 0 0-5.7-1.3M6 11a6 6 0 0 0 9.5 4.9M12 17v4M4 4l16 16',
    video: 'M3 7a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM16 10l5-3v10l-5-3',
    videoOff: 'M16 10l5-3v10l-5-3M3 7v10a2 2 0 0 0 2 2h9a2 2 0 0 0 2-1.5M8 5h6a2 2 0 0 1 2 2v6M3 3l18 18',
    check: 'M5 12.5l4.5 4.5L19 7.5',
    x: 'M6 6l12 12M18 6L6 18',
    left: 'M15 5l-7 7 7 7', right: 'M9 5l7 7-7 7', down: 'M5 9l7 7 7-7',
    search: 'M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM20 20l-4-4',
    calendar: 'M4 6a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v13a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1zM4 10h16M8 2v4M16 2v4',
    message: 'M4 5h16a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 4v-4H4a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z',
    shield: 'M12 3l8 3v6c0 4.5-3.2 8-8 9-4.8-1-8-4.5-8-9V6zM8.5 12l2.5 2.5 4.5-5',
    ear: 'M7 9a5 5 0 0 1 10 0c0 3-2.5 3.5-2.5 6.5a3 3 0 0 1-5.6 1.5M10 9.5a2 2 0 0 1 4 0',
    clock: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3.5 2',
    plus: 'M12 5v14M5 12h14',
    more: 'M5 12h.01M12 12h.01M19 12h.01',
    eyeOff: 'M3 3l18 18M10.5 6.2A9.5 9.5 0 0 1 21 12a12 12 0 0 1-2.4 3.2M6.3 7.8A12 12 0 0 0 3 12a9.5 9.5 0 0 0 12.5 5.2M9.9 10a3 3 0 0 0 4.1 4.1',
    eye: 'M3 12a9.5 9.5 0 0 1 18 0 9.5 9.5 0 0 1-18 0zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
    undo: 'M8 5L4 9l4 4M4 9h10a5 5 0 0 1 0 10h-3',
    alert: 'M12 4l9 16H3zM12 10v4M12 17h.01',
    moon: 'M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z',
    speaker: 'M4 9h4l5-4v14l-5-4H4zM16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12',
    filter: 'M4 5h16l-6 8v6l-4-2v-4z',
    register: 'M5 4h14a1 1 0 0 1 1 1v15a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM8 9l2 2 3-3.5M8 16h8M15 10h1',
    mosque: 'M4 21V11M20 21V11M4 13h16M7 21v-8M17 21v-8M12 4c3 2 4.5 4 4.5 6.5v2.5h-9v-2.5C7.5 8 9 6 12 4zM10 21v-4a2 2 0 0 1 4 0v4M3 21h18',
    flag: 'M5 21V4M5 5h12l-2 4 2 4H5',
    text: 'M5 6h14M5 11h14M5 16h9',
    wifi: 'M4 9.5a12 12 0 0 1 16 0M7 13a7.5 7.5 0 0 1 10 0M10 16.5a3 3 0 0 1 4 0M12 20h.01',
    edit: 'M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4 4',
    send: 'M4 12l16-8-6 16-3-7z',
    star: 'M12 4l2.4 5 5.6.8-4 3.9 1 5.5-5-2.7-5 2.7 1-5.5-4-3.9 5.6-.8z'
  };
  MP.icon = function (name, size) {
    const s = size || 22;
    const span = document.createElement('span');
    span.style.display = 'inline-flex';
    span.innerHTML = `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="${I[name] || I.more}"/></svg>`;
    return span.firstChild;
  };
  MP.initials = (n) => n.replace(/^(Ustadha?|Mrs|Mr)\s+/, '').split(/\s+/).map((p) => p[0]).slice(0, 2).join('').toUpperCase();
  /* Pupils pick a picture (a car, a rocket...) instead of a photo: no child's face is ever stored.
     Teachers have a photo: assets/teacher.jpg if present, otherwise a neutral silhouette. */
  const PICS = {
    car: ['#3D6FB6', '<path d="M5.5 13.5l1.4-3.6A2 2 0 0 1 8.8 8.6h6.4a2 2 0 0 1 1.9 1.3l1.4 3.6M4.5 13.5h15v3.2h-15zM7 16.7v1.4M17 16.7v1.4"/><circle cx="8" cy="15.1" r=".7" fill="#fff"/><circle cx="16" cy="15.1" r=".7" fill="#fff"/>'],
    rocket: ['#7A5AA6', '<path d="M12 4.5c2.6 1.8 3.8 4.6 3.8 7.6l-1.3 3.4h-5l-1.3-3.4c0-3 1.200-5.800 3.800-7.600zM9.500 15.500l-1.700 3M14.500 15.500l1.700 3M12 16.500v3"/><circle cx="12" cy="10.500" r="1.400"/>'],
    ball: ['#C4703C', '<circle cx="12" cy="12" r="6.800"/><path d="M12 9l2.700 2-1 3.100h-3.400l-1-3.100zM12 5.200V9M14.700 11l3.600-1.200M13.700 14.100l2.200 3M10.300 14.100l-2.200 3M9.300 11L5.700 9.800"/>'],
    boat: ['#2F8C94', '<path d="M5 15.500h14l-2 3.500H7zM12 5v9M12 6l5 7h-5M12 8l-4 5h4"/>'],
    plane: ['#4E6E8E', '<path d="M5 12.500l14-6.500-5 13.500-2.500-5.500zM11.500 14l7.500-8"/>'],
    kite: ['#B5546A', '<path d="M12 4.500l4.500 5.500-4.500 7-4.500-7zM7.500 10h9M12 4.500V17M12 17c0 1.500 1.500 1.500 1.500 3"/>'],
    bike: ['#8A7A3A', '<circle cx="7.500" cy="15" r="3"/><circle cx="16.500" cy="15" r="3"/><path d="M7.500 15l3-5.500h4l2 5.500M10.500 9.500L13 15M9.500 9.500h2M14.500 8h1.500"/>']
  };
  const person = '<path d="M12 12.200a3.400 3.400 0 1 0 0-6.800 3.400 3.400 0 0 0 0 6.800zM5.500 20.500a6.500 6.500 0 0 1 13 0" fill="currentColor" stroke="none"/>';
  MP.avatar = function (name, cls) {
    const el = h('div.avatar', { class: cls || '' });
    const st = MP.data && MP.data.students.find((s) => s.name === name || s.name.split(' ')[0] === name);
    if (st && PICS[st.pic]) {
      const [bg, d] = PICS[st.pic];
      el.innerHTML = `<svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.300" stroke-linecap="round" stroke-linejoin="round" style="background:${bg}">${d}</svg>`;
    } else if (/^Ustadh/.test(name)) {
      el.classList.add('pic');
      el.innerHTML = `<svg viewBox="0 0 24 24">${person}</svg>`;
      const img = new Image(); img.alt = name; img.onload = () => { el.textContent = ''; el.append(img); }; img.src = 'assets/teacher.jpg';
    } else el.textContent = MP.initials(name);
    return el;
  };

  /* ---------- made-up data (matches the seed people in docs/04, plus extras) ---------- */
  const MISTAKE = MP.MISTAKE = {
    tajweed: { label: 'Tajweed', hint: 'A rule of recitation', icon: 'flag' },
    pronunciation: { label: 'Pronunciation', hint: 'Letter or vowel', icon: 'speaker' },
    forgot: { label: 'Forgot', hint: 'Needed a prompt', icon: 'clock' },
    wrong_word: { label: 'Wrong word', hint: 'Different or skipped', icon: 'text' },
    stop: { label: 'Stop', hint: 'Wrong place to pause', icon: 'x' }
  };
  MP.data = {
    org: 'Al-Noor Madrasa',
    teacher: { name: 'Ustadh Hamza' },
    classes: [
      { id: 'c1', name: 'Weekend Reading', when: 'Sat & Sun · 10:00 at the mosque', track: 'Reading' },
      { id: 'c2', name: 'Hifz Circle', when: 'Sat & Sun · 11:30 at the mosque', track: 'Hifz' }
    ],
    students: [
      { id: 'ahmed', pic: 'car', name: 'Ahmed Rahman', cls: 'c1', track: 'Reading', online: true, time: '17:30',
        parent: { name: 'Mrs Rahman', lang: 'Urdu', consent: '12 Oct' },
        task: { kind: 'Reading', label: 'At-Tariq · ayah 1–17', page: 591, from: '86:1:1', to: '86:17:4', due: 'today' },
        last: { when: 'Sun · at the mosque', note: 'Read At-Tariq 1–10. Madd letters need care.', marks: 3 },
        attention: 'Same word 3 lessons in a row', level: 2,
        repeats: [{ id: '86:4:3', times: 3, type: 'tajweed' }, { id: '86:9:2', times: 2, type: 'tajweed' }],
        past: ['86:13:2', '86:7:4'],
        att: ['p', 'p', 'l', 'p', 'p', 'p'], attMode: ['m', 'm', 'a', 'a', 'm', 'm'],
        notes: [{ kind: 'Strength', text: 'Confident voice, keeps a steady pace.' }, { kind: 'Weakness', text: 'Rushes madd; shorten the range if tired.' }] },
      { id: 'maryam', pic: 'kite', name: 'Maryam Siddiq', cls: 'c2', track: 'Hifz', online: true, time: '18:00',
        parent: { name: 'Mr Siddiq', lang: 'Arabic', consent: '3 Oct' },
        task: { kind: 'Sabak', label: 'Al-Balad · ayah 1–10', page: 594, from: '90:1:1', to: '90:10:2', due: 'today' },
        last: { when: 'Thu · on a call', note: 'Sabak Al-Fajr 23–30 done. Sabqi needed two prompts.', marks: 2 },
        attention: 'Sabak marked "repeat" twice', level: 1,
        repeats: [{ id: '90:4:3', times: 2, type: 'forgot' }], past: ['90:11:1'],
        att: ['p', 'p', 'p', 'p', 'a', 'p'], attMode: ['m', 'm', 'a', 'a', 'a', 'm'],
        notes: [{ kind: 'Strength', text: 'Strong memory for long ayahs.' }] },
      { id: 'zayd', pic: 'rocket', name: 'Zayd Malik', cls: 'c1', track: 'Reading', online: false, time: '18:30',
        parent: { name: 'Mrs Malik', lang: 'English', consent: '20 Sep' },
        task: { kind: 'Reading', label: 'Al-A‘la · ayah 1–10', page: 591, from: '87:1:1', to: '87:10:3', due: 'tomorrow' },
        last: { when: 'Sun · at the mosque', note: 'Clean reading. Moved on.', marks: 0 },
        attention: null, level: 0, repeats: [], past: [],
        att: ['p', 'p', 'p', 'p', 'p', 'p'], attMode: ['m', 'm', 'a', 'm', 'm', 'a'], notes: [] },
      { id: 'hana', pic: 'boat', name: 'Hana Yusuf', cls: 'c1', track: 'Reading', online: false, time: '19:00',
        parent: { name: 'Mrs Yusuf', lang: 'English', consent: '1 Nov' },
        task: { kind: 'Reading', label: 'Al-Ghashiyah · ayah 1–16', page: 592, from: '88:1:1', to: '88:16:2', due: 'Sat' },
        last: { when: 'Sat · at the mosque', note: 'Good focus.', marks: 1 }, attention: null, level: 0, repeats: [], past: [],
        att: ['p', 'p', 'p', 'l', 'p', 'p'], attMode: ['m', 'm', 'm', 'a', 'm', 'm'], notes: [] },
      { id: 'ibrahim', pic: 'ball', name: 'Ibrahim Khan', cls: 'c2', track: 'Hifz', online: false, time: null,
        parent: { name: 'Mr Khan', lang: 'Urdu', consent: '8 Oct' },
        task: { kind: 'Sabak', label: 'Al-Fajr · ayah 1–14', page: 593, from: '89:1:1', to: '89:14:3', due: 'overdue' },
        last: { when: 'Sat · at the mosque', note: 'Did not finish sabak.', marks: 4 },
        attention: 'Missed 2 calls this week', level: 3, repeats: [], past: [],
        att: ['p', 'a', 'p', 'a', 'a', 'p'], attMode: ['m', 'a', 'm', 'a', 'a', 'm'], notes: [] },
      { id: 'safiya', pic: 'plane', name: 'Safiya Noor', cls: 'c2', track: 'Hifz', online: false, time: null,
        parent: { name: 'Mrs Noor', lang: 'English', consent: '15 Oct' },
        task: { kind: 'Sabak', label: 'Ash-Shams · ayah 1–15', page: 595, from: '91:1:1', to: '91:15:3', due: 'Sat' },
        last: { when: 'Sun · at the mosque', note: 'Sabak and sabqi both clean.', marks: 0 }, attention: null, level: 0, repeats: [], past: [],
        att: ['p', 'p', 'p', 'p', 'p', 'p'], attMode: ['m', 'm', 'a', 'a', 'm', 'm'], notes: [] },
      { id: 'yusuf', pic: 'bike', name: 'Yusuf Karim', cls: 'c1', track: 'Reading', online: false, time: null,
        parent: { name: 'Mr Karim', lang: 'English', consent: null },
        task: { kind: 'Reading', label: 'Al-Fatihah', page: 1, from: '1:1:1', to: '1:7:9', due: 'Sat' },
        last: { when: 'New pupil', note: 'Waiting for the parent to accept the invite.', marks: 0 }, attention: null, level: 0, repeats: [], past: [],
        att: ['n', 'n', 'n', 'n', 'n', 'n'], attMode: ['m', 'm', 'm', 'm', 'm', 'm'], notes: [] }
    ],
    calls: [
      { id: 'k1', student: 'ahmed', when: 'Today', time: '17:30', status: 'next' },
      { id: 'k2', student: 'maryam', when: 'Today', time: '18:00', status: 'upcoming' },
      { id: 'k3', student: 'zayd', when: 'Today', time: '18:30', status: 'upcoming' },
      { id: 'k4', student: 'hana', when: 'Today', time: '19:00', status: 'upcoming' },
      { id: 'k5', student: 'ibrahim', when: 'Today', time: '16:45', status: 'missed', reason: 'No answer' },
      { id: 'k6', student: 'ibrahim', when: 'Wed', time: '17:00', status: 'missed', reason: 'No answer' },
      { id: 'k7', student: 'maryam', when: 'Thu', time: '18:00', status: 'done', dur: '14 min', note: 'Al-Fajr 23–30 · 2 marks', listened: true },
      { id: 'k8', student: 'ahmed', when: 'Wed', time: '17:30', status: 'done', dur: '11 min', note: 'At-Tariq 1–10 · 3 marks', listened: false },
      { id: 'k9', student: 'zayd', when: 'Wed', time: '18:30', status: 'done', dur: '9 min', note: 'Al-A‘la 1–10 · clean', listened: false },
      { id: 'k10', student: 'hana', when: 'Tue', time: '19:00', status: 'dropped', dur: '4 min', reason: 'Connection dropped', note: 'Rejoined after 20 s' }
    ],
    /* parent ↔ teacher messages. There is no chat between a teacher and a child. */
    thread: [
      { from: 'teacher', text: 'Ahmed did well on Sunday. Please listen to him read ayahs 1–10 once a day.', when: 'Sun 12:10' },
      { from: 'parent', text: 'JazakAllah khayr. Can we move Wednesday to 6 pm?', when: 'Mon 18:42' },
      { from: 'teacher', text: 'Yes, 6 pm on Wednesday is fine.', when: 'Mon 19:05' }
    ],
    updates: [
      { id: 'u1', student: 'maryam', status: 'draft', lang: 'English',
        text: 'Maryam recited Al-Fajr, ayahs 23–30, from memory today. She needed two prompts, both in ayah 27. Next sabak: Al-Balad, ayahs 1–10. Please listen to her recite once before Saturday.',
        simple: ['Came to the lesson', 'Recited Al-Fajr 23–30', '2 words to go over', 'Next: Al-Balad 1–10'] },
      { id: 'u2', student: 'zayd', status: 'draft', lang: 'English',
        text: 'Zayd read Al-A‘la, ayahs 1–10, with no mistakes today. Next lesson: Al-Ghashiyah, ayahs 1–8.',
        simple: ['Came to the lesson', 'Read Al-A‘la 1–10', 'No words to go over', 'Next: Al-Ghashiyah 1–8'] },
      { id: 'u3', student: 'ahmed', status: 'sent', lang: 'English', when: 'Sun',
        text: 'Ahmed read At-Tariq, ayahs 1–10, today. Three words to go over, all tajweed (holding the long vowels). Next lesson: ayahs 1–17. Please listen to him read once before Wednesday.',
        simple: ['Came to the lesson', 'Read At-Tariq 1–10', '3 words to go over', 'Next: At-Tariq 1–17'] }
    ]
  };
  MP.student = (id) => MP.data.students.find((s) => s.id === id);
  MP.first = (s) => s.name.split(' ')[0];

  /* ---------- event bus: stands in for the realtime channel lesson:{session_id} ---------- */
  const subs = {};
  MP.bus = {
    on(ev, fn) { (subs[ev] = subs[ev] || []).push(fn); return () => { subs[ev] = subs[ev].filter((f) => f !== fn); }; },
    emit(ev, p) { (subs[ev] || []).slice().forEach((f) => f(p)); (subs['*'] || []).slice().forEach((f) => f(ev, p)); }
  };
  /* shared lesson state so a late joiner can load it, as docs/05 requires */
  MP.lesson = { active: false, ringing: false, student: null, page: null, from: null, to: null, marks: [], hidden: false, parent: false };
  MP.bus.on('*', (ev, p) => {
    const L = MP.lesson;
    if (ev === 'call.ring') Object.assign(L, { ringing: true, student: p.student });
    if (ev === 'call.answer') Object.assign(L, { ringing: false, active: true });
    if (ev === 'call.decline') Object.assign(L, { ringing: false, active: false });
    if (ev === 'page.goto') L.page = p.page;
    if (ev === 'range.set') { L.from = p.from_word; L.to = p.to_word; }
    if (ev === 'mark.add') L.marks.push(p);
    if (ev === 'mark.remove') L.marks = L.marks.filter((m) => m.id !== p.id);
    if (ev === 'text.hidden') L.hidden = p.hidden;
    if (ev === 'parent.listening') L.parent = p.on;
    if (ev === 'session.end') Object.assign(L, { active: false, ringing: false, page: null, from: null, to: null, marks: [], hidden: false, parent: false });
  });

  /* ---------- Quran data ---------- */
  const pages = {};
  MP.loadPage = function (n) {
    if (!pages[n]) pages[n] = fetch(`${MP.ASSETS}pages/${n}.json`).then((r) => r.json()).then((d) => {
      const [, , w, hh] = d.viewBox.split(' ').map(Number);
      const words = d.words.map((a) => ({ id: a[0], text: a[1], line: a[2], x1: Math.min(a[3], a[5]), y1: Math.min(a[4], a[6]), x2: Math.max(a[3], a[5]), y2: Math.max(a[4], a[6]) }));
      return { n, w, h: hh, words, byId: Object.fromEntries(words.map((x) => [x.id, x])) };
    });
    return pages[n];
  };
  MP.pageUrl = (n) => `${MP.ASSETS}pages/${n}.webp`;
  let versesP, indexP;
  MP.verses = () => (versesP = versesP || fetch(MP.ASSETS + 'verses.json').then((r) => r.json()));
  MP.index = () => (indexP = indexP || fetch(MP.ASSETS + 'index.json').then((r) => r.json()));
  MP.surahName = async (n) => { const i = await MP.index(); const s = i.surahs.find((x) => x[0] === +n); return s ? s[1] : 'Surah ' + n; };
  MP.pageTitle = async (n) => { const p = await MP.loadPage(n); const ss = [...new Set(p.words.map((w) => w.id.split(':')[0]))]; return (await Promise.all(ss.map(MP.surahName))).join(' · '); };
  MP.cmp = (a, b) => { const x = a.split(':').map(Number), y = b.split(':').map(Number); return x[0] - y[0] || x[1] - y[1] || x[2] - y[2]; };
  MP.ref = (id) => { const [s, a] = id.split(':'); return `${s}:${a}`; };

  /* A crop of one word from the real page image, so words shown in lists are the printed word. */
  MP.wordCrop = function (page, wordId, height) {
    const el = h('span.wordcrop', { 'aria-label': 'Word ' + wordId });
    MP.loadPage(page).then((p) => {
      const w = p.byId[wordId]; if (!w) return;
      const pad = 2, bw = w.x2 - w.x1 + pad * 2, bh = w.y2 - w.y1 + pad * 2, s = (height || 40) / bh;
      el.style.cssText = `width:${bw * s}px;height:${bh * s}px;background-image:url(${MP.pageUrl(page)});background-size:${p.w * s}px ${p.h * s}px;background-position:${-(w.x1 - pad) * s}px ${-(w.y1 - pad) * s}px`;
    });
    return el;
  };

  /* ---------- the Quran page component ----------
     opts: page, tappable, onWord(word, el), onTurn(page)
     methods: go(page), next(), prev(), mark(id, {rep}), unmark(id), past(ids), range(from,to), hide(bool), clear() */
  MP.QuranPage = function (opts) {
    const o = Object.assign({ page: 1, tappable: false, min: 1, max: 604 }, opts);
    const root = h('div.qpage', { class: o.tappable ? 'tappable' : '' });
    const hidden = h('div.qhidden', MP.icon('eyeOff', 28), h('div.b', 'Reciting from memory'), h('div.t-xs.hint', 'Your teacher has hidden the page'));
    root.append(hidden);
    const st = { page: null, sheet: null, data: null, marks: new Map(), past: new Set(), from: null, to: null };

    function paint() {
      if (!st.sheet || !st.data) return;
      st.sheet.querySelectorAll('.qw').forEach((el) => {
        const id = el.dataset.id, m = st.marks.get(id);
        el.classList.toggle('mark', !!m);
        el.classList.toggle('rep', !!(m && m.rep));
        el.classList.toggle('past', !m && st.past.has(id));
        el.classList.toggle('rs', id === st.from);
        el.classList.toggle('re', id === st.to);
      });
    }
    function fit() {
      if (!st.sheet) return;
      const r = root.getBoundingClientRect();
      st.sheet.classList.toggle('fitw', r.width / r.height < 345 / 550);
    }
    async function go(n, dir) {
      n = Math.max(o.min, Math.min(o.max, n));
      if (n === st.page) return;
      const old = st.sheet, d = dir || (st.page == null ? null : n > st.page ? 'next' : 'prev');
      st.page = n;
      const sheet = h('div.qsheet', { class: d ? 'in-' + d : '' }, h('img', { src: MP.pageUrl(n), alt: 'Quran page ' + n, draggable: 'false' }));
      st.sheet = sheet; root.append(sheet); fit();
      if (old) { old.classList.remove('in-next', 'in-prev'); old.classList.add('out-' + d); setTimeout(() => old.remove(), 340); }
      const data = await MP.loadPage(n);
      if (st.sheet !== sheet) return;
      st.data = data;
      for (const w of data.words) {
        const b = h('button.qw', { 'data-id': w.id, 'aria-label': 'Word ' + w.id, tabindex: o.tappable ? '0' : '-1',
          style: `left:${(w.x1 / data.w) * 100}%;top:${(w.y1 / data.h) * 100}%;width:${((w.x2 - w.x1) / data.w) * 100}%;height:${((w.y2 - w.y1) / data.h) * 100}%` });
        if (o.onWord) b.addEventListener('click', (e) => { e.stopPropagation(); o.onWord(w, b); });
        sheet.append(b);
      }
      paint();
      if (o.onTurn) o.onTurn(n);
    }
    /* swipe: in a mushaf the next page is to the left, so dragging right goes forward */
    let sx = null;
    root.addEventListener('pointerdown', (e) => { sx = e.clientX; });
    root.addEventListener('pointerup', (e) => { if (sx == null || o.locked) return; const dx = e.clientX - sx; sx = null; if (Math.abs(dx) > 50) go(st.page + (dx > 0 ? 1 : -1)); });
    new ResizeObserver(fit).observe(root);
    go(o.page);

    return {
      el: root,
      get page() { return st.page; },
      get data() { return st.data; },
      go, next: () => go(st.page + 1), prev: () => go(st.page - 1),
      mark(id, m) { st.marks.set(id, m || {}); paint(); },
      unmark(id) { st.marks.delete(id); paint(); },
      has: (id) => st.marks.has(id),
      past(ids) { st.past = new Set(ids || []); paint(); },
      range(from, to) { st.from = from; st.to = to; paint(); },
      hide(b) { root.classList.toggle('hidden-text', !!b); },
      clear() { st.marks.clear(); st.from = st.to = null; paint(); },
      lock(b) { o.locked = b; }
    };
  };

  /* ---------- screen, sheet and toast helpers ---------- */
  MP.swap = function (host, node, kind) {
    const old = [...host.children].filter((c) => c.classList.contains('scr') && !c.classList.contains('exit'));
    node.classList.add('scr', 'enter-' + (kind || 'fade'));
    host.append(node);
    old.forEach((o) => { o.classList.add('exit'); setTimeout(() => o.remove(), 200); if (o._cleanup) o._cleanup(); });
    return node;
  };
  MP.sheet = function (host, content, opts) {
    const kind = (opts && opts.kind) || (host.dataset.sheet || 'sheet');
    const scrim = h('div.scrim'), box = h('div.' + kind, content);
    const close = () => { scrim.classList.add('out'); box.classList.add('out'); setTimeout(() => { scrim.remove(); box.remove(); }, 220); if (opts && opts.onClose) opts.onClose(); };
    scrim.addEventListener('click', close);
    host.append(scrim, box);
    return { close, el: box };
  };
  MP.toast = function (host, text) {
    host.querySelectorAll('.toast').forEach((t) => t.remove());
    const t = h('div.toast', text); host.append(t);
    setTimeout(() => { t.classList.add('out'); setTimeout(() => t.remove(), 220); }, 2200);
  };
  MP.uid = () => 'm' + Math.random().toString(36).slice(2, 9);

  /* A scripted teacher, used when only the phone is on screen, so the child's view can be shown alone. */
  MP.scriptedLesson = function (studentId) {
    const s = MP.student(studentId), timers = [];
    const at = (ms, fn) => timers.push(setTimeout(fn, ms));
    const ids = s.repeats.map((r) => r.id).concat(s.past);
    at(600, () => MP.bus.emit('page.goto', { page: s.task.page }));
    at(1800, () => MP.bus.emit('range.set', { from_word: s.task.from, to_word: s.task.to }));
    const made = [];
    ids.slice(0, 3).forEach((id, i) => at(4500 + i * 3200, () => { const m = { id: MP.uid(), word_id: id, type: (s.repeats[i] || {}).type || 'pronunciation' }; made.push(m); MP.bus.emit('mark.add', m); }));
    at(15500, () => made[0] && MP.bus.emit('mark.remove', { id: made[0].id }));
    return () => timers.forEach(clearTimeout);
  };
})();
