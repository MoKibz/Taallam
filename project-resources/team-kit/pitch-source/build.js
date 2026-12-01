const pptxgen = require('pptxgenjs');
const JSZip = require('jszip');
const fs = require('fs');
const path = require('path');
const SKILL = '/Users/khubaibshakh/Library/Application Support/Claude/local-agent-mode-sessions/skills-plugin/e3a135dc-0db5-4b0a-b302-d15b59ee5903/aa90e285-aa45-48aa-abb1-6683877f4108/skills/pptx';
const { applyTheme } = require(path.join(SKILL, 'scripts/apply_theme.js'));

const OUT = process.argv[2] || '/Users/khubaibshakh/Downloads/Taallam pitch/Fable pitch.pptx';
const IMG = (n) => path.join(__dirname, 'img', n);

const THEME = {
  name: 'Taallam',
  headFontFace: 'Calibri',
  bodyFontFace: 'Calibri',
  colors: {
    dk1: '35271C', lt1: 'FFF7E8', dk2: '6B5A48', lt2: 'F5E6C8',
    accent1: '96420A', accent2: 'C8922E', accent3: '765B24',
    accent4: '983C36', accent5: 'EADBBB', accent6: '2B1F16',
    hlink: '96420A', folHlink: '765B24',
  },
};

const pres = new pptxgen();
pres.layout = 'LAYOUT_16x9';
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
pres.title = 'Taallam: Madrassah Next pitch';
const C = pres.SchemeColor;
const INK = C.text1, PAPER = C.background2, TILE = C.background1, SOFT = C.text2;
const RUST = C.accent1, GOLD = C.accent2, LINE = C.accent5, DARK = C.accent6;

for (const [name, bg, titleColor] of [['LIGHT', PAPER, INK], ['DARK', DARK, TILE]]) {
  pres.defineSlideMaster({
    title: name,
    background: { color: bg },
    objects: [
      { placeholder: { options: { name: 'title', type: 'title', x: 0.6, y: 0.74, w: 8.05, h: 1.5, bold: true, color: titleColor, align: 'left', valign: 'top', margin: 0 }, text: '' } },
    ],
  });
}

const builds = [];

/** Every slide says what it is about in the same place: a label, then one headline. */
function head(s, label, title, o = {}, dark = false) {
  s.addText(label.toUpperCase(), { x: 0.6, y: 0.34, w: 7.5, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: dark ? GOLD : RUST, margin: 0, isTextBox: true, objectName: 'Section label' });
  s.addText(title, { placeholder: 'title', fontSize: o.fontSize || 30 });
  if (dark) s.addShape(pres.ShapeType.ellipse, { x: 8.76, y: 0.22, w: 0.66, h: 0.66, fill: { color: PAPER }, line: { type: 'none' }, objectName: 'Logo tile' });
  s.addImage({ path: IMG('logo.png'), x: 8.84, y: 0.3, w: 0.5, h: 0.5, altText: 'Ta’allam logo', objectName: 'Logo' });
}

/** A block: a rounded tile. Dark blocks carry the one thing to remember. */
function tile(s, name, x, y, w, h, dark = false) {
  s.addShape(pres.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.16, fill: { color: dark === true ? DARK : dark || TILE }, line: { type: 'none' }, objectName: name });
}
const T = (s, name, text, o) => s.addText(text, { margin: 0, isTextBox: true, objectName: name, ...o });

// Notes come from the previous version of the deck, one per slide.
const NOTES = [...fs.readFileSync(path.join(__dirname, 'build-v3.js'), 'utf8').matchAll(/s\.addNotes\(`([\s\S]*?)`\);/g)].map((m) => m[1]);
NOTES[5] = NOTES[5].replace('Point at the two screens on this slide and tell the same three steps.', 'Point at the register and the phone on this slide and tell the same three steps.');

const CHIP = ['Why', 'One record', 'Correct once', '46p a pupil', 'One class'];

/** The orb: one rust circle that travels through the whole deck (Morph matches it by name). */
function orb(s, x, y, d) {
  s.addShape(pres.ShapeType.ellipse, { x, y, w: d, h: d, fill: { color: RUST }, line: { type: 'none' }, objectName: '!!orb' });
}
/** A slide's key block. Later slides keep it as a chip in the rail; the last slide opens them all up. */
function block(s, k, x, y, w, h, runs, o = {}) {
  s.addText(runs, { shape: pres.ShapeType.roundRect, x, y, w, h, rectRadius: Math.min(0.16, h / 2), fill: { color: o.fill || DARK }, line: { type: 'none' }, margin: o.margin ?? 14, align: o.align || 'left', valign: o.valign || 'middle', objectName: `!!block${k}` });
}
function rail(s, upTo, dark = false) {
  for (let k = 1; k <= upTo; k++) {
    block(s, k, 0.6 + (k - 1) * 1.32, 5.06, 1.22, 0.34, [{ text: CHIP[k - 1], options: { bold: true, fontSize: 10.5, color: dark ? INK : TILE } }], { fill: dark ? TILE : DARK, margin: 0, align: 'center' });
  }
}
const phone = (s, x, y, h, rotate = 0) => s.addImage({ path: IMG('cut-parent-home.png'), x, y, w: h * 624 / 1300, h, rotate, altText: 'Parent phone: the last six lessons and the teacher’s latest update', objectName: '!!phone' });

// ───────────────────────── 1  Our why
{
  const s = pres.addSlide({ masterName: 'LIGHT' });
  const x0 = 0.75, step = 1.3, d = 0.7, y = 3.0;
  s.addShape(pres.ShapeType.line, { x: x0 + d / 2, y: y + d / 2, w: step * 6, h: 0, line: { color: LINE, width: 2.5 }, objectName: 'Week line' });
  orb(s, x0, y, d);
  head(s, 'Our why', 'We believe a child’s Quran learning should not stop at the mosque door.', { fontSize: 38, h: 1.5, w: 7.9 });
  const days = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  const row = ['Week line'];
  days.forEach((day, i) => {
    const x = x0 + i * step, on = i === 0;
    if (!on) { s.addShape(pres.ShapeType.ellipse, { x, y, w: d, h: d, fill: { color: PAPER }, line: { color: LINE, width: 2.5 }, objectName: `Day ${day}` }); row.push(`Day ${day}`); }
    T(s, `Day ${day} label`, day, { x: x - 0.2, y: y + d + 0.08, w: d + 0.4, h: 0.32, fontSize: 16, bold: on, color: on ? INK : SOFT, align: 'center' });
    row.push(`Day ${day} label`);
  });
  T(s, 'Sat note', 'Three words corrected', { x: x0 - 0.15, y: y - 0.5, w: 3.4, h: 0.4, fontSize: 18, bold: true, color: RUST });
  block(s, 1, 0.6, 4.28, 8.8, 0.82, [
    { text: 'Six days. ', options: { bold: true, fontSize: 24, color: GOLD } },
    { text: 'None of it reaches home.', options: { bold: true, fontSize: 24, color: TILE } },
  ], { margin: 20 });
  s.addNotes(NOTES[0]);
  builds.push([['Sat note'], row]);
}

// ───────────────────────── 2  Our solution
{
  const s = pres.addSlide({ masterName: 'LIGHT' });
  orb(s, 5.75, 0.95, 4.35);
  head(s, 'Our solution', 'Ta’allam carries the teacher’s\ncorrections home.', { fontSize: 30 });
  const blocks = [['Mosque', 'She taps the words he gets wrong.'], ['Online', 'Same Quran page, on a call.'], ['Home', 'He practises. His parent gets her update.']];
  const w = 1.58, gap = 0.1, x0 = 0.6, y0 = 2.1, h = 1.3;
  const g = [];
  blocks.forEach(([hd, body], i) => {
    const x = x0 + i * (w + gap);
    tile(s, `Place ${i + 1} tile`, x, y0, w, h);
    T(s, `Place ${i + 1} head`, hd, { x: x + 0.16, y: y0 + 0.12, w: w - 0.26, h: 0.4, fontSize: 21, bold: true, color: INK });
    T(s, `Place ${i + 1} body`, body, { x: x + 0.16, y: y0 + 0.56, w: w - 0.28, h: 0.7, fontSize: 12.5, color: SOFT, valign: 'top' });
    g.push([`Place ${i + 1} tile`, `Place ${i + 1} head`, `Place ${i + 1} body`]);
  });
  const rw = 3 * w + 2 * gap;
  block(s, 2, x0, 3.5, rw, 0.78, [
    { text: 'One pupil record. ', options: { bold: true, fontSize: 17, color: GOLD } },
    { text: 'It moves with the child.', options: { fontSize: 17, color: TILE } },
  ]);
  T(s, 'Safety text', 'Only the teacher has a camera. Parents can listen in.', { x: x0, y: 4.4, w: rw, h: 0.4, fontSize: 13.5, bold: true, color: INK, valign: 'middle' });
  s.addImage({ path: IMG('cut-student-quran-homework.png'), x: 5.9, y: 1.42, w: 3.5 * 624 / 1300, h: 3.5, rotate: -5, altText: 'Pupil phone: a Quran page with the words the teacher marked', objectName: 'Pupil phone' });
  phone(s, 7.62, 1.22, 3.7, 5);
  rail(s, 1);
  s.addNotes(NOTES[1]);
  builds.push([['Pupil phone'], ...g, ['Safety text']]);
}

// ───────────────────────── 3  Research · Market · USP
{
  const s = pres.addSlide({ masterName: 'LIGHT' });
  orb(s, 8.55, 4.35, 2.3);
  head(s, 'Market research  ·  Market  ·  USP', 'The correction never reaches home.', { fontSize: 34 });
  const w = 2.84, gap = 0.14, x0 = 0.6, y0 = 1.68, h = 3.18, cw = w - 0.5;
  const col = (i, label) => {
    const x = x0 + i * (w + gap);
    tile(s, `${label} tile`, x, y0, w, h);
    T(s, `${label} label`, label.toUpperCase(), { x: x + 0.25, y: y0 + 0.2, w: cw, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: RUST });
    return x + 0.25;
  };
  let x = col(0, 'Research');
  const a = ['Research tile', 'Research label'];
  [['“Calls, chats and recordings, all in different apps.”', 'Online Quran academy founder'], ['“Notes in a paper book never reach home.”', 'Teacher and madrasa parent'], ['“The committee holds the budget.”', 'e-maktab exhibitor']].forEach(([said, who], i) => {
    T(s, `Heard ${i + 1}`, [{ text: said, options: { bold: true, fontSize: 14, color: INK, breakLine: true } }, { text: who, options: { fontSize: 11.5, color: SOFT } }], { x, y: y0 + 0.6 + i * 0.86, w: cw, h: 0.8, valign: 'top' });
    a.push(`Heard ${i + 1}`);
  });
  x = col(1, 'Market');
  T(s, 'Market big', 'UK madrasas and online Quran academies', { x, y: y0 + 0.6, w: cw, h: 1.2, fontSize: 21, bold: true, color: INK, valign: 'top' });
  T(s, 'Market lines', [
    { text: 'We start with ', options: { color: SOFT } }, { text: 'those already teaching in person and online.', options: { bold: true, color: INK, breakLine: true } },
    { text: 'The committee buys. Families do not pay us.', options: { color: SOFT } },
  ], { x, y: y0 + 1.82, w: cw, h: 1.25, fontSize: 13.5, valign: 'top', paraSpaceAfter: 6 });
  block(s, 3, x0 + 2 * (w + gap), y0, w, h, [
    { text: 'USP', options: { bold: true, fontSize: 13, charSpacing: 3, color: GOLD, breakLine: true } },
    { text: 'Correct once.', options: { bold: true, fontSize: 20, color: TILE, breakLine: true } },
    { text: 'Practise at home.', options: { bold: true, fontSize: 20, color: TILE, breakLine: true } },
    { text: 'Pick it up next lesson.', options: { bold: true, fontSize: 20, color: TILE, breakLine: true } },
    { text: ' ', options: { fontSize: 8, breakLine: true } },
    { text: 'Qutor ', options: { bold: true, fontSize: 13.5, color: GOLD } }, { text: 'has the online classroom.', options: { fontSize: 13.5, color: LINE, breakLine: true } },
    { text: 'IlmFlow ', options: { bold: true, fontSize: 13.5, color: GOLD } }, { text: 'has the tracking.', options: { fontSize: 13.5, color: LINE, breakLine: true } },
    { text: 'Ta’allam ', options: { bold: true, fontSize: 13.5, color: GOLD } }, { text: 'joins the whole journey.', options: { bold: true, fontSize: 13.5, color: TILE } },
  ], { margin: 16, valign: 'top' });
  rail(s, 2);
  s.addNotes(NOTES[2]);
  builds.push([a, ['Market tile', 'Market label', 'Market big', 'Market lines']]);
}

// ───────────────────────── 4  Commercial model
{
  const s = pres.addSlide({ masterName: 'LIGHT' });
  orb(s, 6.35, 1.42, 3.05);
  head(s, 'Commercial model', 'A madrasa pays from 46p a pupil.', { fontSize: 34, w: 6.6 });
  const w = 2.62, gap = 0.2, x0 = 0.6, y0 = 1.68, h = 2.45;
  const g = [];
  const step = (i, hd) => {
    const x = x0 + i * (w + gap);
    tile(s, `Step ${i + 1} tile`, x, y0, w, h);
    T(s, `Step ${i + 1} number`, String(i + 1), { shape: pres.ShapeType.ellipse, x: x + 0.22, y: y0 + 0.2, w: 0.4, h: 0.4, fill: { color: DARK }, color: TILE, bold: true, fontSize: 14, align: 'center', valign: 'middle', isTextBox: undefined });
    T(s, `Step ${i + 1} head`, hd, { x: x + 0.74, y: y0 + 0.2, w: w - 0.9, h: 0.4, fontSize: 16, bold: true, color: INK, valign: 'middle' });
    const names = [`Step ${i + 1} tile`, `Step ${i + 1} number`, `Step ${i + 1} head`];
    s.addShape(pres.ShapeType.rightArrow, { x: x + w - 0.04, y: y0 + h / 2 - 0.16, w: 0.3, h: 0.32, fill: { color: GOLD }, line: { type: 'none' }, objectName: `Arrow ${i + 1}` });
    names.push(`Arrow ${i + 1}`);
    g.push(names);
    return { x, names };
  };
  let st = step(0, 'Pick a plan');
  [['Starter', '£69'], ['Pro', '£179'], ['Enterprise', 'from £349']].forEach(([n, p], j) => {
    const y = y0 + 0.8 + j * 0.52;
    s.addShape(pres.ShapeType.roundRect, { x: st.x + 0.22, y, w: w - 0.44, h: 0.43, rectRadius: 0.1, fill: { color: PAPER }, line: { type: 'none' }, objectName: `Plan ${j + 1} pill` });
    T(s, `Plan ${j + 1} name`, n, { x: st.x + 0.36, y, w: 1.1, h: 0.43, fontSize: 13.5, color: INK, valign: 'middle' });
    T(s, `Plan ${j + 1} price`, p, { x: st.x + 1.2, y, w: w - 1.56, h: 0.43, fontSize: 13.5, bold: true, color: RUST, align: 'right', valign: 'middle' });
    st.names.push(`Plan ${j + 1} pill`, `Plan ${j + 1} name`, `Plan ${j + 1} price`);
  });
  st = step(1, 'Share one pool');
  [['5', 'teachers'], ['150', 'pupils'], ['375', 'live hours online']].forEach(([n, l], j) => {
    T(s, `Pool ${j + 1}`, [{ text: n, options: { bold: true, fontSize: 23, color: INK } }, { text: '  ' + l, options: { fontSize: 13.5, color: SOFT } }], { x: st.x + 0.26, y: y0 + 0.8 + j * 0.52, w: w - 0.4, h: 0.43, valign: 'middle' });
    st.names.push(`Pool ${j + 1}`);
  });
  T(s, 'Cost figure', '46p', { x: 6.35, y: 1.95, w: 3.05, h: 1.25, fontSize: 72, bold: true, color: TILE, align: 'center', valign: 'middle' });
  T(s, 'Cost label', 'per pupil a month', { x: 6.35, y: 3.15, w: 3.05, h: 0.4, fontSize: 16, bold: true, color: TILE, align: 'center', valign: 'middle' });
  T(s, 'Cost small', 'on a full Starter plan', { x: 6.35, y: 3.5, w: 3.05, h: 0.34, fontSize: 12.5, color: LINE, align: 'center', valign: 'middle' });
  block(s, 4, 0.6, 4.28, 5.44, 0.62, [
    { text: '450 pupils paying £40 a month: ', options: { fontSize: 13.5, color: LINE } },
    { text: 'Pro is about 1% of fees.', options: { bold: true, fontSize: 13.5, color: TILE } },
  ]);
  rail(s, 3);
  s.addNotes(NOTES[3]);
  builds.push([...g, ['Cost figure', 'Cost label', 'Cost small']]);
}

// ───────────────────────── 5  Partnerships and growth
{
  const s = pres.addSlide({ masterName: 'LIGHT' });
  const y0 = 1.68, h = 2.48;
  head(s, 'Partnerships  ·  Growth', 'Grow through the communities that already teach.', { fontSize: 27 });
  tile(s, 'Partnerships tile', 0.6, y0, 4.33, h);
  T(s, 'Partnerships label', 'PARTNERSHIPS WE ARE BUILDING', { x: 0.85, y: y0 + 0.2, w: 3.9, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: RUST });
  const pg = [['Partnerships tile', 'Partnerships label']];
  [['e-maktab', 'Introduces us to madrasas using its software'], ['Online Quran academy', 'Gives us our first pilot class'], ['Convert support adviser', 'Advises now, promotes us at launch']].forEach(([who, gives], i) => {
    T(s, `Partner ${i + 1}`, [{ text: who, options: { bold: true, fontSize: 15, color: INK, breakLine: true } }, { text: gives, options: { fontSize: 13, color: SOFT } }], { x: 0.85, y: y0 + 0.62 + i * 0.6, w: 3.9, h: 0.56, valign: 'top' });
    pg.push([`Partner ${i + 1}`]);
  });
  tile(s, 'Growth tile', 5.07, y0, 4.33, h);
  T(s, 'Growth label', 'GROWTH', { x: 5.32, y: y0 + 0.2, w: 3, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: RUST });
  const years = [['Now', 'A working prototype'], ['Year 1', 'One class, then first paying madrasas'], ['Year 3', '100 UK madrasas through partners'], ['Year 5', 'Every pupil’s record, UK and abroad']];
  const gg = [['Growth tile', 'Growth label', 'Growth line']];
  s.addShape(pres.ShapeType.line, { x: 5.44, y: y0 + 0.82, w: 0, h: 1.32, line: { color: LINE, width: 2 }, objectName: 'Growth line' });
  years.forEach(([when, what], i) => {
    const y = y0 + 0.64 + i * 0.44, last = i === years.length - 1;
    const names = [`Year ${i + 1} when`, `Year ${i + 1} what`];
    if (last) orb(s, 5.31, y + 0.05, 0.26);
    else { s.addShape(pres.ShapeType.ellipse, { x: 5.35, y: y + 0.09, w: 0.18, h: 0.18, fill: { color: INK }, line: { type: 'none' }, objectName: `Year ${i + 1} dot` }); names.push(`Year ${i + 1} dot`); }
    T(s, `Year ${i + 1} when`, when, { x: 5.7, y, w: 0.8, h: 0.36, fontSize: 14, bold: true, color: RUST, valign: 'middle' });
    T(s, `Year ${i + 1} what`, what, { x: 6.48, y, w: 2.85, h: 0.36, fontSize: 13, bold: last, color: INK, valign: 'middle' });
    gg.push(names);
  });
  block(s, 5, 0.6, 4.28, 8.8, 0.64, [
    { text: 'Our ask:  ', options: { fontSize: 20, color: LINE } },
    { text: 'one madrasa, one class, four weeks.', options: { bold: true, fontSize: 20, color: TILE } },
  ], { margin: 20 });
  rail(s, 4);
  s.addNotes(NOTES[4]);
  builds.push([...pg, ...gg]);
}

// ───────────────────────── 6  Live demonstration
{
  const s = pres.addSlide({ masterName: 'DARK' });
  orb(s, 7.15, 1.75, 4.7);
  head(s, 'Live demonstration', 'You are the teacher.', { fontSize: 38 }, true);
  const g = [];
  ['Fix Ahmed’s attendance', 'Approve his update', 'See it on his mum’s phone'].forEach((h, i) => {
    const y = 1.75 + i * 0.66;
    T(s, `Demo ${i + 1} number`, String(i + 1), { shape: pres.ShapeType.ellipse, x: 0.6, y, w: 0.46, h: 0.46, fill: { color: GOLD }, color: DARK, bold: true, fontSize: 15, align: 'center', valign: 'middle', isTextBox: undefined });
    T(s, `Demo ${i + 1}`, h, { x: 1.2, y, w: 2.3, h: 0.46, fontSize: 15, bold: true, color: TILE, valign: 'middle' });
    g.push([`Demo ${i + 1} number`, `Demo ${i + 1}`]);
  });
  const iw = 3.3;
  s.addImage({ path: IMG('teacher-register.png'), x: 3.7, y: 1.62, w: iw, h: iw * 1106 / 1400, altText: 'The teacher’s register with Ahmed’s attendance', objectName: 'Register screen' });
  phone(s, 7.5, 1.25, 3.6, 6);
  T(s, 'Close line', [{ text: 'We are not replacing the mosque. ', options: { color: TILE } }, { text: 'We are extending its reach.', options: { color: GOLD, bold: true } }], { x: 0.6, y: 4.3, w: 6.5, h: 0.62, fontSize: 18, valign: 'middle' });
  rail(s, 5, true);
  s.addNotes(NOTES[5]);
  builds.push([['Register screen'], ...g, ['Close line']]);
}

// ───────────────────────── 7  All together
{
  const s = pres.addSlide({ masterName: 'DARK' });
  orb(s, 7.45, 1.55, 3.4);
  head(s, 'Ta’allam', 'All together.', { fontSize: 38 }, true);
  const y1 = 1.62, y2 = 2.76, y3 = 3.9, hh = 1.02;
  const two = (big, small, o = {}) => [
    { text: big, options: { bold: true, fontSize: o.size || 18, color: o.light ? TILE : INK, breakLine: true } },
    { text: small, options: { fontSize: 13, color: o.light ? LINE : SOFT } },
  ];
  block(s, 1, 0.6, y1, 3.5, hh, two('Beyond the mosque door', 'The correction reaches home'), { fill: TILE });
  block(s, 2, 4.22, y1, 3.0, hh, two('One pupil record', 'Mosque · Online · Home'), { fill: TILE });
  block(s, 3, 0.6, y2, 3.5, hh, two('Correct once. Practise at home.', 'Pick it up next lesson', { size: 16 }), { fill: TILE });
  block(s, 4, 4.22, y2, 3.0, hh, two('From 46p a pupil', '£69 a month to start'), { fill: TILE });
  s.addText(two('The teacher approves every update', 'Only the teacher has a camera', { size: 16 }), { shape: pres.ShapeType.roundRect, x: 0.6, y: y3, w: 3.5, h: hh, rectRadius: 0.16, fill: { color: TILE }, line: { type: 'none' }, margin: 14, valign: 'middle', objectName: 'Safety block' });
  block(s, 5, 4.22, y3, 3.0, hh, two('One madrasa. One class.', 'Four weeks. That is our ask.', { light: true, size: 16 }), { fill: RUST });
  phone(s, 7.75, 1.5, 3.55, 0);
  s.addNotes(NOTES[6]);
  builds.push([['Safety block']]);
}

// ───────────────────────── motion
// Morph moves the orb, the phone and the blocks from slide to slide. Everything else fades in after it.
const MORPH = '<mc:AlternateContent xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"><mc:Choice xmlns:p159="http://schemas.microsoft.com/office/powerpoint/2015/09/main" Requires="p159"><p:transition spd="slow"><p159:morph option="byObject"/></p:transition></mc:Choice><mc:Fallback><p:transition spd="slow"><p:fade/></p:transition></mc:Fallback></mc:AlternateContent>';
function timingXml(xml, groups, first) {
  const idOf = (name) => {
    const esc = name.replace(/&/g, '&amp;').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const m = xml.match(new RegExp(`<p:cNvPr id="(\\d+)" name="${esc}"`));
    if (!m) throw new Error('no shape named ' + name);
    return m[1];
  };
  let id = 3;
  const DUR = 450, GAP = 250;
  let delay = first ? 300 : 500;
  const pars = groups.map((grp) => {
    const effects = grp.map((name, i) => {
      const sp = idOf(name);
      return `<p:par><p:cTn id="${id++}" presetID="10" presetClass="entr" presetSubtype="0" fill="hold" nodeType="${i === 0 ? 'afterEffect' : 'withEffect'}"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst><p:set><p:cBhvr><p:cTn id="${id++}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn><p:tgtEl><p:spTgt spid="${sp}"/></p:tgtEl><p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr><p:to><p:strVal val="visible"/></p:to></p:set><p:animEffect transition="in" filter="fade"><p:cBhvr><p:cTn id="${id++}" dur="${DUR}"/><p:tgtEl><p:spTgt spid="${sp}"/></p:tgtEl></p:cBhvr></p:animEffect></p:childTnLst></p:cTn></p:par>`;
    }).join('');
    const out = `<p:par><p:cTn id="${id++}" fill="hold"><p:stCondLst><p:cond delay="${delay}"/></p:stCondLst><p:childTnLst>${effects}</p:childTnLst></p:cTn></p:par>`;
    delay += DUR + GAP;
    return out;
  }).join('');
  const transition = first ? '<p:transition spd="med"><p:fade/></p:transition>' : MORPH;
  return `${transition}<p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst><p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst><p:par><p:cTn id="${id++}" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>${pars}</p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn><p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst><p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst></p:seq></p:childTnLst></p:cTn></p:par></p:tnLst></p:timing>`;
}

(async () => {
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  if (process.env.NO_ANIM) return console.log('wrote (no animation)', OUT);
  const zip = await JSZip.loadAsync(fs.readFileSync(OUT));
  for (let i = 0; i < builds.length; i++) {
    const f = `ppt/slides/slide${i + 1}.xml`;
    let xml = await zip.file(f).async('string');
    xml = xml.replace('</p:sld>', timingXml(xml, builds[i], i === 0) + '</p:sld>');
    zip.file(f, xml);
  }
  fs.writeFileSync(OUT, await zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' }));
  console.log('wrote', OUT);
})().catch((e) => { console.error(e); process.exit(1); });
