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
      { placeholder: { options: { name: 'title', type: 'title', x: 0.6, y: 0.78, w: 8.8, h: 0.8, fontSize: 30, bold: true, color: titleColor, align: 'left', valign: 'top', margin: 0 }, text: '' } },
    ],
  });
}

const builds = [];

/** Every slide says what it is about in the same place: a label, then one headline. */
function frame(layout, label, title, titleOpts = {}) {
  const s = pres.addSlide({ masterName: layout });
  const dark = layout === 'DARK';
  s.addText(label.toUpperCase(), { x: 0.6, y: 0.36, w: 7.5, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: dark ? GOLD : RUST, margin: 0, isTextBox: true, objectName: 'Section label' });
  s.addText(title, { placeholder: 'title', ...titleOpts });
  if (dark) s.addShape(pres.ShapeType.ellipse, { x: 8.76, y: 0.22, w: 0.66, h: 0.66, fill: { color: PAPER }, line: { type: 'none' }, objectName: 'Logo tile' });
  s.addImage({ path: IMG('logo.png'), x: 8.84, y: 0.3, w: 0.5, h: 0.5, altText: 'Ta’allam logo', objectName: 'Logo' });
  return s;
}

/** A block: a rounded tile. Dark blocks carry the one thing to remember. */
function tile(s, name, x, y, w, h, dark = false) {
  s.addShape(pres.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.16, fill: { color: dark === true ? DARK : dark || TILE }, line: { type: 'none' }, objectName: name });
}
const T = (s, name, text, o) => s.addText(text, { margin: 0, isTextBox: true, objectName: name, ...o });

// ───────────────────────── 1  Our why
{
  const s = frame('LIGHT', 'Our why', 'We believe a child’s Quran learning should not stop at the mosque door.', { fontSize: 34, h: 1.25 });
  const days = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  const x0 = 0.75, step = 1.3, d = 0.7, y = 3.05;
  const first = [], rest = [];
  s.addShape(pres.ShapeType.line, { x: x0 + d / 2, y: y + d / 2, w: step * 6, h: 0, line: { color: LINE, width: 2.5 }, objectName: 'Week line' });
  days.forEach((day, i) => {
    const x = x0 + i * step, on = i === 0;
    s.addShape(pres.ShapeType.ellipse, { x, y, w: d, h: d, fill: { color: on ? RUST : PAPER }, line: { color: on ? RUST : LINE, width: 2.5 }, objectName: `Day ${day}` });
    T(s, `Day ${day} label`, day, { x: x - 0.2, y: y + d + 0.1, w: d + 0.4, h: 0.34, fontSize: 16, bold: on, color: on ? INK : SOFT, align: 'center' });
    (on ? first : rest).push(`Day ${day}`, `Day ${day} label`);
  });
  T(s, 'Sat note', 'Three words corrected', { x: x0 - 0.15, y: y - 0.55, w: 3, h: 0.4, fontSize: 18, bold: true, color: RUST });
  T(s, 'Gap note', 'Six days. None of it reaches home.', { x: x0 + step, y: y - 0.55, w: step * 5 + d, h: 0.4, fontSize: 18, bold: true, color: INK, align: 'right' });
  s.addNotes(`OUR WHY. Start with why (Simon Sinek's Golden Circle): the belief first, the product later.

"On Saturday a teacher hears Ahmed read at the mosque. She corrects three words. Then six days pass before she hears him again. His mum wants to help, but she does not know which words.

We believe a child's Quran learning should not stop at the mosque door."

Stop there. Do not explain the product on this slide.

Keep in your head: Ahmed is a made-up pupil. The problem comes from our conversations at the Expo, including a teacher who is also a madrasa parent.

Source: Madrassah Next track brief, https://mosqueexpo.com/hackathon/madrassah-next/`);
  builds.push([['Week line', ...first, 'Sat note'], [...rest, 'Gap note']]);
}

// ───────────────────────── 2  Our solution
{
  const s = frame('LIGHT', 'Our solution', 'Ta’allam carries the teacher’s corrections home.');
  const blocks = [
    ['Mosque', 'She taps the words he gets wrong.'],
    ['Online', 'Same Quran page, on a call.'],
    ['Home', 'He practises. His parent gets her update.'],
  ];
  const w = 1.7, gap = 0.12, x0 = 0.6, y0 = 1.7, h = 1.55;
  const g = [];
  blocks.forEach(([head, body], i) => {
    const x = x0 + i * (w + gap);
    tile(s, `Place ${i + 1} tile`, x, y0, w, h);
    T(s, `Place ${i + 1} head`, head, { x: x + 0.18, y: y0 + 0.16, w: w - 0.3, h: 0.45, fontSize: 24, bold: true, color: INK });
    T(s, `Place ${i + 1} body`, body, { x: x + 0.18, y: y0 + 0.68, w: w - 0.32, h: 0.8, fontSize: 14, color: SOFT, valign: 'top' });
    g.push([`Place ${i + 1} tile`, `Place ${i + 1} head`, `Place ${i + 1} body`]);
  });
  const rw = 3 * w + 2 * gap;
  tile(s, 'Record tile', x0, 3.37, rw, 0.95, true);
  T(s, 'Record text', [
    { text: 'One pupil record. ', options: { bold: true, color: GOLD } },
    { text: 'It moves with the child to any teacher.', options: { color: TILE } },
  ], { x: x0 + 0.28, y: 3.37, w: rw - 0.56, h: 0.95, fontSize: 18, valign: 'middle' });
  tile(s, 'Safety tile', x0, 4.44, rw, 0.72);
  T(s, 'Safety text', 'Only the teacher has a camera. Parents can listen in.', { x: x0 + 0.28, y: 4.44, w: rw - 0.56, h: 0.72, fontSize: 14, bold: true, color: INK, valign: 'middle' });
  const ph = 3.66, pw = ph * 624 / 1300;
  s.addImage({ path: IMG('cut-student-quran-homework.png'), x: 6.02, y: 1.5, w: pw, h: ph, altText: 'Pupil phone: a Quran page with the words the teacher marked', objectName: 'Pupil phone' });
  s.addImage({ path: IMG('cut-parent-home.png'), x: 7.74, y: 1.5, w: pw, h: ph, altText: 'Parent phone: the last six lessons and the teacher’s latest update', objectName: 'Parent phone' });
  s.addNotes(`OUR SOLUTION.

"Ta'allam carries the teacher's corrections home. At the mosque she taps the exact words Ahmed gets wrong. Online, they read the same Quran page on a call, and her marks appear on his page. At home he practises those words, and his parent gets an update the teacher wrote and approved.

It is one pupil record. It belongs to the child, so it moves with him to any teacher.

And it is built for a mosque committee to trust: only the teacher has a camera, and a parent can always listen in."

All of this works in the prototype. The phones are real screens with a made-up pupil.

If asked what is not built: payments, lesson recording, a provider verification process, and any AI.
Safety rules: https://github.com/kas021/Madhouse/blob/main/docs/06-safety.md`);
  builds.push([...g, ['Record tile', 'Record text'], ['Safety tile', 'Safety text'], ['Pupil phone'], ['Parent phone']]);
}

// ───────────────────────── 3  Research · Market · USP
{
  const s = frame('LIGHT', 'Market research  ·  Market  ·  USP', 'The correction never reaches home.');
  const w = 2.84, gap = 0.14, x0 = 0.6, y0 = 1.7, h = 3.45;
  const head = (i, label, dark) => {
    const x = x0 + i * (w + gap);
    tile(s, `${label} tile`, x, y0, w, h, dark);
    T(s, `${label} label`, label.toUpperCase(), { x: x + 0.25, y: y0 + 0.22, w: w - 0.5, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: dark ? GOLD : RUST });
    return x + 0.25;
  };
  const cw = w - 0.5;
  // Research: what people told us
  let x = head(0, 'Research');
  const heard = [
    ['“Calls, chats and recordings, all in different apps.”', 'Online Quran academy founder'],
    ['“Notes in a paper book never reach home.”', 'Teacher and madrasa parent'],
    ['“The committee holds the budget.”', 'e-maktab exhibitor'],
  ];
  const a = ['Research tile', 'Research label'];
  heard.forEach(([said, who], i) => {
    T(s, `Heard ${i + 1}`, [
      { text: said, options: { bold: true, fontSize: 14, color: INK, breakLine: true } },
      { text: who, options: { fontSize: 11.5, color: SOFT } },
    ], { x, y: y0 + 0.66 + i * 0.92, w: cw, h: 0.86, valign: 'top' });
    a.push(`Heard ${i + 1}`);
  });
  // Market: who buys
  x = head(1, 'Market');
  T(s, 'Market big', 'UK madrasas and online Quran academies', { x, y: y0 + 0.66, w: cw, h: 1.25, fontSize: 22, bold: true, color: INK, valign: 'top' });
  T(s, 'Market lines', [
    { text: 'We start with ', options: { color: SOFT } },
    { text: 'those already teaching in person and online.', options: { bold: true, color: INK, breakLine: true } },
    { text: 'The committee buys. Families do not pay us.', options: { color: SOFT } },
  ], { x, y: y0 + 2.0, w: cw, h: 1.3, fontSize: 14, valign: 'top', paraSpaceAfter: 8 });
  const b = ['Market tile', 'Market label', 'Market big', 'Market lines'];
  // USP
  x = head(2, 'USP', true);
  T(s, 'USP big', [{ text: 'Correct once.', options: { breakLine: true } }, { text: 'Practise at home.', options: { breakLine: true } }, { text: 'Pick it up next lesson.' }], { x, y: y0 + 0.66, w: cw, h: 1.25, fontSize: 19, bold: true, color: TILE, valign: 'top' });
  T(s, 'USP lines', [
    { text: 'Qutor ', options: { bold: true, color: GOLD } }, { text: 'has the online classroom.', options: { color: LINE, breakLine: true } },
    { text: 'IlmFlow ', options: { bold: true, color: GOLD } }, { text: 'has the tracking.', options: { color: LINE, breakLine: true } },
    { text: 'Ta’allam ', options: { bold: true, color: GOLD } }, { text: 'joins the whole journey.', options: { bold: true, color: TILE } },
  ], { x, y: y0 + 2.0, w: cw, h: 1.3, fontSize: 14, valign: 'top', paraSpaceAfter: 5 });
  const c = ['USP tile', 'USP label', 'USP big', 'USP lines'];
  s.addNotes(`MARKET RESEARCH, MARKET AND USP. Three blocks, in that order. The headline is the finding.

RESEARCH. "We asked people how they teach today. An online Quran academy founder described juggling calls, messages and recordings in different apps, with nobody looking at the same text. A teacher who is also a madrasa parent told us notes in a paper book never reach home. And an e-maktab exhibitor told us the committee holds the budget, so the committee is who we must convince."

MARKET. "So our market is UK madrasas and online Quran academies. We start with the ones already teaching both in person and online, because they feel this gap most. The committee buys. Families do not pay us."

USP. "Good tools exist. Qutor has the online classroom. IlmFlow has the tracking. Ta'allam joins the whole journey: correct a word once, practise it at home, pick it up at the next lesson."

The lines in quotation marks are our notes of what each person said, not word-for-word quotes. Say "they told us", not "they said, quote".
If asked how many people: four conversations at the Expo (the fourth was a convert support adviser). They were exploratory. Nobody is paying yet.
If asked how big the market is: there is no official register of madrasas. The 2021 Census counts 3.9 million Muslims in England and Wales (https://www.ons.gov.uk/peoplepopulationandcommunity/culturalidentity/religion/bulletins/religionenglandandwales/census2021). That is a population, not a customer count.

Qutor: https://qutor.com/faqs   IlmFlow: https://ilmflow.co.uk/   e-maktab: https://e-maktab.co.uk/`);
  builds.push([a, b, c]);
}

// ───────────────────────── 4  Commercial model
{
  const s = frame('LIGHT', 'Commercial model', 'A madrasa pays from 46p a pupil.');
  const w = 2.84, gap = 0.14, x0 = 0.6, y0 = 1.7, h = 2.5;
  const g = [];
  const step = (i, head, dark = false) => {
    const x = x0 + i * (w + gap);
    tile(s, `Step ${i + 1} tile`, x, y0, w, h, dark);
    T(s, `Step ${i + 1} number`, String(i + 1), { shape: pres.ShapeType.ellipse, x: x + 0.25, y: y0 + 0.22, w: 0.4, h: 0.4, fill: { color: dark ? GOLD : RUST }, color: dark ? DARK : TILE, bold: true, fontSize: 14, align: 'center', valign: 'middle', isTextBox: undefined });
    T(s, `Step ${i + 1} head`, head, { x: x + 0.78, y: y0 + 0.22, w: w - 1.0, h: 0.4, fontSize: 17, bold: true, color: dark ? TILE : INK, valign: 'middle' });
    const names = [`Step ${i + 1} tile`, `Step ${i + 1} number`, `Step ${i + 1} head`];
    if (i > 0) {
      s.addShape(pres.ShapeType.rightArrow, { x: x - gap - 0.1, y: y0 + h / 2 - 0.17, w: 0.34, h: 0.34, fill: { color: GOLD }, line: { type: 'none' }, objectName: `Arrow ${i}` });
      names.push(`Arrow ${i}`);
    }
    g.push(names);
    return { x, names };
  };
  let st = step(0, 'Pick a monthly plan');
  [['Starter', '£69'], ['Pro', '£179'], ['Enterprise', 'from £349']].forEach(([n, p], j) => {
    const y = y0 + 0.82 + j * 0.53;
    s.addShape(pres.ShapeType.roundRect, { x: st.x + 0.25, y, w: w - 0.5, h: 0.44, rectRadius: 0.1, fill: { color: PAPER }, line: { type: 'none' }, objectName: `Plan ${j + 1} pill` });
    T(s, `Plan ${j + 1} name`, n, { x: st.x + 0.4, y, w: 1.1, h: 0.44, fontSize: 14, color: INK, valign: 'middle' });
    T(s, `Plan ${j + 1} price`, p, { x: st.x + 1.3, y, w: w - 1.7, h: 0.44, fontSize: 14, bold: true, color: RUST, align: 'right', valign: 'middle' });
    st.names.push(`Plan ${j + 1} pill`, `Plan ${j + 1} name`, `Plan ${j + 1} price`);
  });
  st = step(1, 'Share one pool');
  [['5', 'teachers'], ['150', 'pupils'], ['375', 'live hours online']].forEach(([n, l], j) => {
    const y = y0 + 0.82 + j * 0.53;
    T(s, `Pool ${j + 1}`, [{ text: n, options: { bold: true, fontSize: 24, color: INK } }, { text: '  ' + l, options: { fontSize: 14, color: SOFT } }], { x: st.x + 0.28, y, w: w - 0.5, h: 0.44, valign: 'middle' });
    st.names.push(`Pool ${j + 1}`);
  });
  st = step(2, 'What it costs', true);
  T(s, 'Cost figure', '46p', { x: st.x + 0.25, y: y0 + 0.74, w: w - 0.5, h: 1.0, fontSize: 60, bold: true, color: GOLD, valign: 'middle' });
  T(s, 'Cost label', 'per pupil a month, on a full Starter plan', { x: st.x + 0.28, y: y0 + 1.76, w: w - 0.56, h: 0.6, fontSize: 14, color: TILE, valign: 'top' });
  st.names.push('Cost figure', 'Cost label');

  tile(s, 'Example strip', x0, y0 + h + 0.14, 8.8, 0.8);
  T(s, 'Example text', [
    { text: 'A madrasa with 450 pupils paying £40 a month: ', options: { color: SOFT } },
    { text: 'Pro is about 1% of its fees.', options: { bold: true, color: INK } },
  ], { x: x0 + 0.3, y: y0 + h + 0.14, w: 8.2, h: 0.8, fontSize: 16, valign: 'middle' });
  s.addNotes(`COMMERCIAL MODEL. Three steps, left to right.

"The madrasa pays, not the family. Step one: the committee picks a monthly plan. Starter is 69 pounds, Pro is 179, Enterprise starts from 349.

Step two: the whole school shares one pool. On Starter that is five teachers, 150 pupils and 375 live hours for online lessons. Lessons at the mosque, homework and a parent listening in use none of those hours.

Step three: with a full Starter plan that is 46 pence per pupil a month. On Pro it is about 40 pence.

To put that in context: one UK mosque advertises 40 pounds per pupil a month. A madrasa with 450 pupils at that fee collects 18,000 pounds a month. Our Pro plan would be about one per cent of that."

Say once: these are the prices we plan to test. No school has paid yet.

The 1% line is an example, not a promise. It uses the £40 weekday fee Luton Central Mosque advertises (https://lutoncentralmosque.org/services/madrassa/), 450 fully paying pupils, and £179 for Pro. A weekend maktab can have a much smaller budget.

A teacher on their own: Free with 5 pupils and 7.5 live hours; Go US$4.99 with 10 pupils and 28 hours; Individual Pro US$14.99 with 30 pupils and 90 hours.
School plans: Starter £69: 5 teachers, 150 pupils, 375 hours. Pro £179: 15, 450, 1,125. Enterprise from £349: 30, 900, 2,250 at the starting price.
Other published prices: IBEAMS £15, £30, £60 a month (https://www.ibeuk.org/pricing/). IlmFlow 25p per active pupil, £15 minimum (https://ilmflow.co.uk/#pricing).`);
  builds.push([...g, ['Example strip', 'Example text']]);
}

// ───────────────────────── 5  Partnerships and growth
{
  const s = frame('LIGHT', 'Partnerships  ·  Growth', 'Grow through the communities that already teach.');
  const y0 = 1.7, h = 2.62;
  tile(s, 'Partnerships tile', 0.6, y0, 4.33, h);
  T(s, 'Partnerships label', 'PARTNERSHIPS WE ARE BUILDING', { x: 0.85, y: y0 + 0.2, w: 3.9, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: RUST });
  const partners = [
    ['e-maktab', 'Introduces us to madrasas using its software'],
    ['Online Quran academy', 'Gives us our first pilot class'],
    ['Convert support adviser', 'Advises now, promotes us at launch'],
  ];
  const pg = [['Partnerships tile', 'Partnerships label']];
  partners.forEach(([who, gives], i) => {
    const y = y0 + 0.66 + i * 0.63;
    T(s, `Partner ${i + 1}`, [
      { text: who, options: { bold: true, fontSize: 15, color: INK, breakLine: true } },
      { text: gives, options: { fontSize: 13, color: SOFT } },
    ], { x: 0.85, y, w: 3.9, h: 0.58, valign: 'top' });
    pg.push([`Partner ${i + 1}`]);
  });
  tile(s, 'Growth tile', 5.07, y0, 4.33, h, true);
  T(s, 'Growth label', 'GROWTH', { x: 5.32, y: y0 + 0.2, w: 3, h: 0.3, fontSize: 13, bold: true, charSpacing: 3, color: GOLD });
  const years = [
    ['Now', 'A working prototype'],
    ['Year 1', 'One class, then first paying madrasas'],
    ['Year 3', '100 UK madrasas through partners'],
    ['Year 5', 'Every pupil’s record, UK and abroad'],
  ];
  const gg = [['Growth tile', 'Growth label']];
  s.addShape(pres.ShapeType.line, { x: 5.42, y: y0 + 0.86, w: 0, h: 1.4, line: { color: SOFT, width: 1.5 }, objectName: 'Growth line' });
  gg[0].push('Growth line');
  years.forEach(([when, what], i) => {
    const y = y0 + 0.68 + i * 0.47;
    const last = i === years.length - 1;
    s.addShape(pres.ShapeType.ellipse, { x: 5.33, y: y + 0.09, w: 0.18, h: 0.18, fill: { color: last ? GOLD : TILE }, line: { type: 'none' }, objectName: `Year ${i + 1} dot` });
    T(s, `Year ${i + 1} when`, when, { x: 5.66, y, w: 0.8, h: 0.36, fontSize: 14, bold: true, color: GOLD, valign: 'middle' });
    T(s, `Year ${i + 1} what`, what, { x: 6.45, y, w: 2.85, h: 0.36, fontSize: 13.5, bold: last, color: TILE, valign: 'middle', fit: 'shrink' });
    gg.push([`Year ${i + 1} dot`, `Year ${i + 1} when`, `Year ${i + 1} what`]);
  });
  tile(s, 'Ask tile', 0.6, y0 + h + 0.14, 8.8, 0.76, RUST);
  T(s, 'Ask text', [
    { text: 'Our ask:  ', options: { color: LINE } },
    { text: 'one madrasa, one class, four weeks.', options: { bold: true, color: TILE } },
  ], { x: 0.9, y: y0 + h + 0.14, w: 8.2, h: 0.76, fontSize: 22, valign: 'middle' });
  s.addNotes(`PARTNERSHIPS AND GROWTH. Left block: who helps us and what they give us. Right block: where we are going. Bottom: the ask.

PARTNERSHIPS. "We grow through the communities that already teach. We are building three relationships. e-maktab makes management software for madrasas, and can introduce us to madrasas that already use it. An online Quran academy can give us our first pilot class. And a convert support adviser is advising us now and has offered to promote us at launch."

Say plainly, once: "These are conversations today, not signed partnerships."

GROWTH. "Today, a working prototype. In year one, one class, then our first paying madrasas. By year three, 100 UK madrasas, reached through those partners. By year five, we want Ta'allam to be the Quran record every pupil carries from teacher to teacher, in the UK and abroad."

OUR ASK. "One madrasa, one class, four weeks. If you can introduce us to a headteacher who can decide, that is what we need today."

Check before you present: "100 UK madrasas" and "UK and abroad" are goals written for this slide. Change them if the team has agreed different targets. For scale: 100 madrasas on Starter would be £6,900 a month.

Before any pilot with real pupils: DBS checks, the DfE code of practice for out-of-school settings, and a data protection impact assessment under the ICO Children's Code.
DfE: https://www.gov.uk/government/publications/keeping-children-safe-in-out-of-school-settings-code-of-practice
e-maktab: https://e-maktab.co.uk/`);
  builds.push([...pg, ...gg, ['Ask tile', 'Ask text']]);
}

// ───────────────────────── 6  Live demonstration
{
  const s = frame('DARK', 'Live demonstration', 'You are the teacher.');
  const steps = ['Fix Ahmed’s attendance', 'Approve his update', 'See it on his mum’s phone'];
  const g = [];
  steps.forEach((h, i) => {
    const y = 1.8 + i * 0.74;
    T(s, `Demo ${i + 1} number`, String(i + 1), { shape: pres.ShapeType.ellipse, x: 0.6, y, w: 0.48, h: 0.48, fill: { color: GOLD }, color: DARK, bold: true, fontSize: 16, align: 'center', valign: 'middle', isTextBox: undefined });
    T(s, `Demo ${i + 1}`, h, { x: 1.25, y, w: 2.3, h: 0.48, fontSize: 16, bold: true, color: TILE, valign: 'middle', fit: 'shrink' });
    g.push([`Demo ${i + 1} number`, `Demo ${i + 1}`]);
  });
  const iw = 2.84, ih = iw * 1106 / 1400;
  s.addImage({ path: IMG('teacher-register.png'), x: 3.7, y: 1.7, w: iw, h: ih, altText: 'The teacher’s register with Ahmed’s attendance', objectName: 'Register screen' });
  s.addImage({ path: IMG('teacher-approved-update.png'), x: 3.7 + iw + 0.12, y: 1.7, w: iw - 0.1, h: (iw - 0.1) * 1106 / 1400, altText: 'The update for Ahmed’s guardian', objectName: 'Update screen' });
  T(s, 'Close line', [
    { text: 'We are not replacing the mosque. ', options: { color: TILE } },
    { text: 'We are extending its reach.', options: { color: GOLD, bold: true } },
  ], { x: 0.6, y: 4.3, w: 8.8, h: 0.7, fontSize: 24, valign: 'middle' });
  s.addNotes(`LIVE DEMONSTRATION. The judge drives; you talk.

Before you walk on: teacher device signed in and on Today. Parent phone open on Ahmed's home, in your other hand. Check which attendance value Ahmed has and match your first line to it.

1. Hand over the teacher device. "You are Ahmed's teacher. His attendance is wrong: he arrived late. Could you correct it?" The judge opens the register and changes Ahmed's entry. "One tap, and the earlier entry stays in the history."
2. "Now tell his guardian how the lesson went." The judge opens Updates, reads the teacher's note and approves it. "Nothing reaches a parent until a teacher approves it."
3. Hold up the parent phone. The update is there. Tap Simple, then Listen.

Close: "We are not replacing the mosque. We are extending its reach."

If anything breaks, do not debug on stage. Point at the two screens on this slide and tell the same three steps.

Do not promise: AI tajweed detection, lesson recording, payments, or a finished verification process. Every person shown is made up.`);
  builds.push([['Register screen', 'Update screen'], ...g, ['Close line']]);
}

// ───────────────────────── 7  All together
{
  const s = frame('DARK', 'Ta’allam', 'All together.');
  const g = [];
  const b = (name, x, y, w, h, big, small, o = {}) => {
    tile(s, `${name} tile`, x, y, w, h, o.fill || false);
    T(s, `${name} text`, [
      { text: big, options: { bold: true, fontSize: o.size || 19, color: o.fill ? TILE : o.rust ? RUST : INK, breakLine: !!small } },
      ...(small ? [{ text: small, options: { fontSize: 13, color: o.fill ? LINE : SOFT } }] : []),
    ], { x: x + 0.22, y, w: w - 0.44, h, valign: 'middle' });
    g.push([`${name} tile`, `${name} text`]);
  };
  const y1 = 1.7, y2 = 2.86, y3 = 4.02, hh = 1.04;
  b('Why', 0.6, y1, 3.5, hh, 'Beyond the mosque door', 'The correction reaches home');
  b('Places', 4.22, y1, 3.36, hh, 'Mosque · Online · Home', 'One pupil record');
  b('USP', 0.6, y2, 3.5, hh, 'Correct once. Practise at home.', 'Pick it up next lesson', { size: 17 });
  b('Price', 4.22, y2, 1.62, hh, '£69', 'a month', { size: 30, rust: true });
  b('Per pupil', 5.96, y2, 1.62, hh, '46p', 'per pupil', { size: 30, rust: true });
  b('Safety', 0.6, y3, 3.5, hh, 'The teacher approves every update', 'Only the teacher has a camera', { size: 17 });
  b('Ask', 4.22, y3, 3.36, hh, 'One madrasa. One class.', 'Four weeks. That is our ask.', { fill: RUST });
  const ph = 3.5, pw = ph * 624 / 1300;
  s.addImage({ path: IMG('cut-parent-home.png'), x: 7.72, y: 1.63, w: pw, h: ph, altText: 'Parent phone with the teacher’s update', objectName: 'Summary phone' });
  s.addNotes(`ALL TOGETHER. Every block from the talk on one slide. Leave it up for questions.

"That is Ta'allam. The correction reaches home. One pupil record across the mosque, online and home. A teacher approves every update. From 69 pounds a month. And our ask: one madrasa, one class, four weeks."

This is a seventh slide. If the rules allow only six, delete it: the talk still ends on the demonstration.`);
  builds.push([...g, ['Summary phone']]);
}

// ───────────────────────── animations: each block fades in after the one before
function timingXml(xml, groups) {
  const idOf = (name) => {
    const esc = name.replace(/&/g, '&amp;').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const m = xml.match(new RegExp(`<p:cNvPr id="(\\d+)" name="${esc}"`));
    if (!m) throw new Error('no shape named ' + name);
    return m[1];
  };
  let id = 3;
  const DUR = 500, GAP = 350;
  let delay = 300;
  const pars = groups.map((grp) => {
    const effects = grp.map((name, i) => {
      const sp = idOf(name);
      return `<p:par><p:cTn id="${id++}" presetID="10" presetClass="entr" presetSubtype="0" fill="hold" nodeType="${i === 0 ? 'afterEffect' : 'withEffect'}"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst><p:set><p:cBhvr><p:cTn id="${id++}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn><p:tgtEl><p:spTgt spid="${sp}"/></p:tgtEl><p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr><p:to><p:strVal val="visible"/></p:to></p:set><p:animEffect transition="in" filter="fade"><p:cBhvr><p:cTn id="${id++}" dur="${DUR}"/><p:tgtEl><p:spTgt spid="${sp}"/></p:tgtEl></p:cBhvr></p:animEffect></p:childTnLst></p:cTn></p:par>`;
    }).join('');
    const out = `<p:par><p:cTn id="${id++}" fill="hold"><p:stCondLst><p:cond delay="${delay}"/></p:stCondLst><p:childTnLst>${effects}</p:childTnLst></p:cTn></p:par>`;
    delay += DUR + GAP;
    return out;
  }).join('');
  return `<p:transition spd="med"><p:fade/></p:transition><p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst><p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst><p:par><p:cTn id="${id++}" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>${pars}</p:childTnLst></p:cTn></p:par></p:childTnLst></p:cTn><p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst><p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst></p:seq></p:childTnLst></p:cTn></p:par></p:tnLst></p:timing>`;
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
    xml = xml.replace('</p:sld>', timingXml(xml, builds[i]) + '</p:sld>');
    zip.file(f, xml);
  }
  fs.writeFileSync(OUT, await zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' }));
  console.log('wrote', OUT);
})().catch((e) => { console.error(e); process.exit(1); });
