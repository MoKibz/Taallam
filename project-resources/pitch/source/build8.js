// Ta'allam pitch, version 5: black-and-white "Uber deck" layout system with our own content.

{
  const _p = require('path'), _f = require('fs');
  const _out = process.argv[2];
  if (_out && _f.existsSync(_p.join(_p.dirname(_out), '~$' + _p.basename(_out)))) {
    console.error('STOP: ' + _out + ' is open in PowerPoint. Writing over an open deck breaks its pictures. Close it or use a new file name.');
    process.exit(1);
  }
}
const pptxgen = require('pptxgenjs');
const JSZip = require('jszip');
const fs = require('fs');
const path = require('path');
const React = require('react');
const ReactDOMServer = require('react-dom/server');
const sharp = require('sharp');
const lu = require('react-icons/lu');
const SKILL = '/Users/khubaibshakh/Library/Application Support/Claude/local-agent-mode-sessions/skills-plugin/e3a135dc-0db5-4b0a-b302-d15b59ee5903/aa90e285-aa45-48aa-abb1-6683877f4108/skills/pptx';
const { applyTheme } = require(path.join(SKILL, 'scripts/apply_theme.js'));

const OUT = process.argv[2];
const IMG = (n) => path.join(__dirname, 'img', n);

const THEME = {
  name: 'Taallam mono',
  headFontFace: 'Calibri',
  bodyFontFace: 'Calibri',
  colors: {
    dk1: '111111', lt1: 'FFFFFF', dk2: '5F5F5F', lt2: 'F3F1EC',
    accent1: '96420A', accent2: 'E3A63B', accent3: '9A9A9A',
    accent4: '983C36', accent5: 'DDD9D0', accent6: '2A2A2A',
    hlink: '96420A', folHlink: '765B24',
  },
};
const HEX = { ink: '111111', white: 'FFFFFF', rust: '96420A', gold: 'E3A63B', grey: '9A9A9A' };

const pres = new pptxgen();
pres.layout = 'LAYOUT_16x9';
pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
pres.title = 'Taallam: Madrassah Next pitch';
const C = pres.SchemeColor;
const INK = C.text1, WHITE = C.background1, SOFT = C.text2, PANEL = C.background2;
const RUST = C.accent1, GOLD = C.accent2, GREY = C.accent3, LINE = C.accent5, CHAR = C.accent6;

for (const [name, bg, col] of [['WHITE', WHITE, INK], ['BLACK', INK, WHITE]]) {
  pres.defineSlideMaster({
    title: name,
    background: { color: bg },
    objects: [{ placeholder: { options: { name: 'title', type: 'title', x: 0.6, y: 0.42, w: 6.5, h: 0.5, bold: true, color: col, align: 'left', valign: 'middle', margin: 0 }, text: '' } }],
  });
}

const builds = [];
const T = (s, name, text, o) => s.addText(text, { margin: 0, isTextBox: true, objectName: name, ...o });

async function icon(name, hex) {
  const svg = ReactDOMServer.renderToStaticMarkup(React.createElement(lu[name], { size: 256, color: '#' + hex, strokeWidth: 1.5 }));
  return 'image/png;base64,' + (await sharp(Buffer.from(svg)).png().toBuffer()).toString('base64');
}

/** A slide: small plain title top-left, the logo top-right. */
function slide(dark, title) {
  const s = pres.addSlide({ masterName: dark ? 'BLACK' : 'WHITE' });
  s.addText(title, { placeholder: 'title', fontSize: 22 });
  return s;
}
function logo(s, dark) {
  if (dark) s.addShape(pres.ShapeType.ellipse, { x: 8.86, y: 0.3, w: 0.6, h: 0.6, fill: { color: WHITE }, line: { type: 'none' }, objectName: 'Logo tile' });
  s.addImage({ path: IMG('logo.png'), x: 8.93, y: 0.37, w: 0.46, h: 0.46, altText: 'Ta’allam logo', objectName: 'Logo' });
}
/** Words in **stars** take the accent colour, like the one highlighted phrase per line in the reference deck. */
function rich(text, base, accent, size) {
  return text.split(/(\*\*[^*]+\*\*)/).filter(Boolean).map((p) => p.startsWith('**')
    ? { text: p.slice(2, -2), options: { bold: true, color: accent, fontSize: size } }
    : { text: p, options: { color: base, fontSize: size } });
}
/** Icon on the left, one short line on the right. */
async function row(s, name, iconName, dark, x, y, w, text, o = {}) {
  const d = o.icon || 0.46;
  s.addImage({ data: await icon(iconName, dark ? HEX.white : HEX.ink), x, y: y + ((o.h || 0.7) - d) / 2, w: d, h: d, altText: '', objectName: `${name} icon` });
  T(s, name, rich(text, dark ? WHITE : INK, dark ? GOLD : RUST, o.size || 14), { x: x + d + 0.24, y, w: w - d - 0.24, h: o.h || 0.7, valign: 'middle' });
  return [`${name} icon`, name];
}
const label = (s, name, text, x, y, w, dark) => T(s, name, text.toUpperCase(), { x, y, w, h: 0.28, fontSize: 11, bold: true, charSpacing: 3, color: dark ? GOLD : RUST });

(async () => {
  // ───────────── 0  Cover
  {
    const s = pres.addSlide({ masterName: 'BLACK' });
    s.addShape(pres.ShapeType.ellipse, { x: 4.35, y: 0.85, w: 1.3, h: 1.3, fill: { color: WHITE }, line: { type: 'none' }, objectName: 'Cover logo tile' });
    s.addImage({ path: IMG('logo.png'), x: 4.5, y: 1.0, w: 1.0, h: 1.0, altText: 'Ta’allam logo', objectName: 'Cover logo' });
    T(s, 'Cover wordmark', 'Ta’allam', { x: 0.6, y: 2.3, w: 8.8, h: 1.15, fontSize: 72, bold: true, color: WHITE, align: 'center', valign: 'middle' });
    s.addNotes(`COVER. Say your names and one line: "We are Ta'allam. We help a teacher's corrections reach home." Then move on. Do not spend more than five seconds here.`);
    builds.push({ hideTitle: true, groups: [['Cover wordmark']] });
  }

  // ───────────── 1  Our why
  {
    const s = slide(false, 'Our why');
    // right-hand panel, where the reference deck puts a photo
    s.addShape(pres.ShapeType.rect, { x: 5.9, y: 0, w: 4.1, h: 5.625, fill: { color: INK }, line: { type: 'none' }, objectName: 'Week panel' });
    logo(s, true);
    T(s, 'Belief', 'A child’s Quran learning should not stop at the mosque door.', { x: 0.6, y: 1.1, w: 4.9, h: 1.15, fontSize: 25, bold: true, color: INK, valign: 'top' });
    const g = [];
    g.push(await row(s, 'Why 1', 'LuSchool', false, 0.6, 2.45, 4.9, 'Madrasa is **Saturday and Sunday**. The teacher hears each pupil read and corrects the words they misread.', { h: 0.8 }));
    g.push(await row(s, 'Why 2', 'LuHouse', false, 0.6, 3.35, 4.9, 'Then **Monday to Friday**: five days with no teacher.', { h: 0.7 }));
    g.push(await row(s, 'Why 3', 'LuCircleHelp', false, 0.6, 4.15, 4.9, 'Families **do not know which words** to practise.', { h: 0.7 }));
    T(s, 'Five', '5 days', { x: 5.9, y: 1.35, w: 4.1, h: 1.1, fontSize: 66, bold: true, color: GOLD, align: 'center', valign: 'middle' });
    T(s, 'Five label', 'between lessons, every week', { x: 5.9, y: 2.42, w: 4.1, h: 0.4, fontSize: 16, color: WHITE, align: 'center', valign: 'middle' });
    const days = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    const dots = [];
    days.forEach((d, i) => {
      const on = i < 2, x = 6.22 + i * 0.52;
      s.addShape(pres.ShapeType.ellipse, { x, y: 3.45, w: 0.36, h: 0.36, fill: on ? { color: GOLD } : { type: 'none' }, line: { color: on ? GOLD : GREY, width: 1.5 }, objectName: `Day ${d}` });
      T(s, `Day ${d} label`, d, { x: x - 0.08, y: 3.88, w: 0.52, h: 0.26, fontSize: 11, bold: on, color: on ? WHITE : GREY, align: 'center' });
      dots.push(`Day ${d}`, `Day ${d} label`);
    });
    s.addNotes(`OUR WHY. Belief first, product later (the Golden Circle).

"Madrasa is Saturday and Sunday. The teacher hears each pupil read and corrects the words they misread.
Then Monday to Friday: five days with no teacher. Families want to help, but they do not know which words to practise.
We believe a child's Quran learning should not stop at the mosque door."

The gap is five days because a weekend madrasa teaches on Saturday and Sunday.
Where this comes from: a secondary school teacher who is also a madrasa parent told us notes kept in a paper book made it hard to support practice at home.`);
    builds.push({ groups: [['Belief'], ['Five', 'Five label', ...dots], ...g] });
  }

  // ───────────── 2  Our solution
  {
    const s = slide(true, 'Our solution');
    logo(s, true);
    T(s, 'Solution line', 'Ta’allam carries the teacher’s corrections home.', { x: 0.6, y: 1.05, w: 5.6, h: 0.9, fontSize: 25, bold: true, color: WHITE, valign: 'top' });
    const g = [];
    const cells = [
      ['LuSchool', 'In the **madrasa or maktab**, the teacher takes the register and marks the exact words a pupil misreads.'],
      ['LuVideo', '**Online**, teacher and pupil read the same Quran page on a call.'],
      ['LuHouse', 'At **home**, the pupil practises those words and the parent gets the teacher’s update.'],
      ['LuLayers', '**One pupil record** that moves with the child to any teacher.'],
    ];
    for (let i = 0; i < cells.length; i++) {
      const x = 0.6 + (i % 2) * 2.95, y = 2.1 + Math.floor(i / 2) * 1.15;
      g.push(await row(s, `Solution ${i + 1}`, cells[i][0], true, x, y, 2.75, cells[i][1], { h: 1.0, size: 12.5, icon: 0.42 }));
    }
    T(s, 'Who line', rich('For **madrasas, maktabs and mosques**. **Individual teachers** can join too.', WHITE, GOLD, 14), { x: 0.6, y: 4.55, w: 5.9, h: 0.5, valign: 'middle' });
    const ph = 3.9, pw = ph * 624 / 1300;
    s.addImage({ path: IMG('cut-student-quran-homework.png'), x: 6.35, y: 1.25, w: pw, h: ph, altText: 'Pupil phone: a Quran page with the words the teacher marked', objectName: 'Pupil phone' });
    s.addImage({ path: IMG('cut-parent-home.png'), x: 8.0, y: 1.25, w: pw, h: ph, altText: 'Parent phone: the last six lessons and the teacher’s latest update', objectName: 'Parent phone' });
    s.addNotes(`OUR SOLUTION.

"Ta'allam carries the teacher's corrections home.
In the madrasa or maktab, the teacher takes the register and marks the exact words a pupil misreads.
Online, teacher and pupil read the same Quran page on a call.
At home, the pupil practises those words, and the parent gets the teacher's update.
It is one pupil record, and it moves with the child to any teacher.
It is built for madrasas, maktabs and mosques. An individual teacher can sign up on their own too."

All of this works in the prototype. The phones are real screens with a made-up pupil.
Safety, if asked: only the teacher has a camera, the pupil is audio only, there is no private chat, a parent can listen in, and nothing is sent to a parent until the teacher approves it.
Not built: payments, lesson recording, a process for verifying providers, any AI.`);
    builds.push({ groups: [['Solution line'], ['Pupil phone', 'Parent phone'], ...g, ['Who line']] });
  }

  // ───────────── 3  Market research and market
  {
    const s = slide(false, 'Market research and market');
    logo(s, false);
    label(s, 'Research label', 'What we learned · 4 conversations', 0.6, 1.15, 4.4, false);
    const g1 = ['Research label'];
    const learned = [
      ['LuMessageSquareText', 'An online Quran academy teaches through “**calls, chats and recordings, all in different apps**”.'],
      ['LuNotebookPen', 'Notes kept in a **paper book** are hard for a parent to act on at home.'],
      ['LuLandmark', 'The **committee decides the budget**, so the school is the customer, not the family.'],
      ['LuUsers', 'It should be **designed with the learners** who will use it.'],
    ];
    for (let i = 0; i < learned.length; i++) g1.push(...await row(s, `Learned ${i + 1}`, learned[i][0], false, 0.6, 1.5 + i * 0.86, 4.35, learned[i][1], { h: 0.8, size: 13, icon: 0.42 }));
    s.addShape(pres.ShapeType.line, { x: 5.15, y: 1.2, w: 0, h: 3.75, line: { color: LINE, width: 1 }, objectName: 'Divider' });
    label(s, 'Market label', 'Who it is for', 5.4, 1.15, 4, false);
    const g2 = ['Divider', 'Market label'];
    const who = [
      ['LuSchool', '**Madrasas and hifz programmes**'],
      ['LuVideo', '**Online Quran academies**'],
      ['LuCalendarDays', '**Weekend maktabs**'],
      ['LuUserRound', '**Individual teachers**'],
    ];
    for (let i = 0; i < who.length; i++) g2.push(...await row(s, `Who ${i + 1}`, who[i][0], false, 5.4, 1.5 + i * 0.86, 4.0, who[i][1], { h: 0.8, size: 15, icon: 0.42 }));
    s.addNotes(`MARKET RESEARCH AND MARKET.

WHAT WE LEARNED. "We had four conversations at the Expo before we settled the product.
The founder of an online Quran academy told us they teach through calls, chats and recordings, all in different apps.
A teacher who is also a madrasa parent told us notes kept in a paper book are hard to act on at home.
We learned that the committee decides the budget, so the school is our customer, not the family.
And a convert support adviser told us to design it with the learners who will use it."

WHO IT IS FOR. "That gives us four kinds of customer: madrasas and hifz programmes, online Quran academies, weekend maktabs and individual teachers."

The only quotation on the slide is the academy founder's. Everything else is our summary.
Honest limits: four exploratory conversations, no paying customer, no pilot yet. There is no official register of UK madrasas, so we will size the market from a checked list. For scale only: the 2021 Census counts 3.9 million Muslims in England and Wales.
Source: team Expo notes and the revised UK market research, 28 November 2026.`);
    builds.push({ groups: [g1, g2] });
  }

  // ───────────── 4  USP
  {
    const s = slide(true, 'Our USP');
    logo(s, true);
    T(s, 'USP line', 'One record, from the madrasa, to the online lesson, to home.', { x: 0.6, y: 1.05, w: 8.0, h: 0.5, fontSize: 23, bold: true, color: WHITE, valign: 'middle' });
    const cols = ['In the madrasa', 'Live online lesson', 'Practice at home'];
    const cx = (i) => 4.35 + i * 1.75;
    const heads = [];
    cols.forEach((c, i) => { T(s, `Col ${i + 1}`, c, { x: cx(i), y: 1.82, w: 1.6, h: 0.34, fontSize: 12.5, bold: true, color: GREY, align: 'center', valign: 'middle' }); heads.push(`Col ${i + 1}`); });
    const rowsData = [
      ['Qutor', 'Tutor marketplace with an online classroom', [0, 1, 0]],
      ['IlmFlow', 'Registers, progress, fees and parent updates', [1, 0, 0]],
      ['Ta’allam', 'The madrasa lesson, the online lesson and home', [1, 1, 1]],
    ];
    const g = [heads];
    rowsData.forEach(([name, desc, marks], r) => {
      const y = 2.28 + r * 0.9, us = r === 2, names = [];
      if (us) { s.addShape(pres.ShapeType.roundRect, { x: 0.45, y: y - 0.06, w: 9.1, h: 0.86, rectRadius: 0.12, fill: { color: WHITE }, line: { type: 'none' }, objectName: 'Us band' }); names.push('Us band'); }
      T(s, `Row ${r + 1} name`, [
        { text: name, options: { bold: true, fontSize: us ? 20 : 17, color: us ? INK : WHITE, breakLine: true } },
        { text: desc, options: { fontSize: 11.5, color: us ? SOFT : GREY } },
      ], { x: 0.7, y, w: 3.5, h: 0.74, valign: 'middle' });
      names.push(`Row ${r + 1} name`);
      marks.forEach((m, i) => {
        const d = 0.4, x = cx(i) + 0.8 - d / 2;
        s.addShape(pres.ShapeType.ellipse, { x, y: y + 0.17, w: d, h: d, fill: m ? { color: us ? RUST : GOLD } : { type: 'none' }, line: { color: m ? (us ? RUST : GOLD) : SOFT, width: 1.5, dashType: m ? 'solid' : 'dash' }, objectName: `Mark ${r + 1}-${i + 1}` });
        names.push(`Mark ${r + 1}-${i + 1}`);
      });
      g.push(names);
    });
    s.addNotes(`OUR USP. Let the picture do the work. Point at each row.

"Here is what each product advertises.
Qutor is a tutor marketplace with an online classroom. It lives in the live online lesson.
IlmFlow does registers, progress, fees and parent updates. It lives in the madrasa office.
Ta'allam covers all three: the lesson in the madrasa, the live online lesson, and practice at home, in one pupil record."

A filled circle means the product advertises that part of the journey. An empty circle means we did not find it in their published description; it does not mean they could never do it.
Source: each product's public pages as summarised in our market research (Qutor: tutor marketplace and a virtual classroom with a synchronised Quran and parental viewing; IlmFlow: registers, Quran and hifz progress, fees and parent updates). https://qutor.com/faqs  https://ilmflow.co.uk/
Do not say "the only one". Others overlap in places: Quraniya and SAHAB AI teach online, Tehfiz handles hifz corrections, Tarteel does AI mistake detection.`);
    builds.push({ groups: [['USP line'], ...g] });
  }

  // ───────────── 5  Commercial model: the plans
  {
    const s = slide(false, 'Commercial model');
    logo(s, false);
    T(s, 'Includes', rich('Every plan includes the **register, the shared Quran page, home practice and parent updates**.', INK, RUST, 14), { x: 0.6, y: 1.02, w: 8.2, h: 0.4, valign: 'middle' });
    const plans = [
      ['Madrasa Starter', '£69', ['5 teachers', '150 pupils', '375 live hours'], '46p a pupil when full', false],
      ['Madrasa Pro', '£179', ['15 teachers', '450 pupils', '1,125 live hours'], 'About 40p a pupil when full', true],
      ['Madrasa Enterprise', 'from £349', ['30 teachers', '900 pupils', '2,250 live hours'], 'About 39p a pupil when full', false],
    ];
    const g = [];
    plans.forEach(([name, price, items, sell, dark], i) => {
      const x = 0.6 + i * 2.98, y = 1.58, w = 2.84, h = 2.4, n = `Plan ${i + 1}`;
      s.addShape(pres.ShapeType.roundRect, { x, y, w, h, rectRadius: 0.12, fill: { color: dark ? INK : WHITE }, line: { color: dark ? INK : LINE, width: 1.25 }, objectName: `${n} card` });
      T(s, `${n} name`, name, { x: x + 0.22, y: y + 0.16, w: w - 0.44, h: 0.3, fontSize: 13, bold: true, color: dark ? GOLD : RUST });
      T(s, `${n} price`, [{ text: price, options: { bold: true, fontSize: 28, color: dark ? WHITE : INK } }, { text: '  a month', options: { fontSize: 11.5, color: dark ? GREY : SOFT } }], { x: x + 0.22, y: y + 0.46, w: w - 0.44, h: 0.55, valign: 'middle' });
      T(s, `${n} items`, items.map((t, j) => ({ text: t, options: { fontSize: 13.5, color: dark ? WHITE : INK, breakLine: j < items.length - 1 } })), { x: x + 0.22, y: y + 1.04, w: w - 0.44, h: 0.82, valign: 'top', paraSpaceAfter: 2 });
      s.addShape(pres.ShapeType.roundRect, { x: x + 0.18, y: y + h - 0.5, w: w - 0.36, h: 0.36, rectRadius: 0.1, fill: { color: dark ? GOLD : PANEL }, line: { type: 'none' }, objectName: `${n} sell pill` });
      T(s, `${n} sell`, sell, { x: x + 0.18, y: y + h - 0.5, w: w - 0.36, h: 0.36, fontSize: 12, bold: true, color: INK, align: 'center', valign: 'middle' });
      g.push([`${n} card`, `${n} name`, `${n} price`, `${n} items`, `${n} sell pill`, `${n} sell`]);
    });
    // individual teachers
    s.addShape(pres.ShapeType.roundRect, { x: 0.6, y: 4.14, w: 8.8, h: 0.98, rectRadius: 0.12, fill: { color: PANEL }, line: { type: 'none' }, objectName: 'Teacher band' });
    s.addImage({ data: await icon('LuUserRound', HEX.ink), x: 0.82, y: 4.4, w: 0.44, h: 0.44, altText: '', objectName: 'Teacher icon' });
    T(s, 'Teacher head', [{ text: 'Individual teachers', options: { bold: true, fontSize: 14, color: INK, breakLine: true } }, { text: 'One teacher, their own pupils', options: { fontSize: 11.5, color: SOFT } }], { x: 1.42, y: 4.14, w: 2.2, h: 0.98, valign: 'middle' });
    const solo = [['FREE', '£0', '5 pupils · 7.5 hours'], ['GO', '£4.99', '10 pupils · 28 hours'], ['PLUS', '£14.99', '30 pupils · 90 hours']];
    const tg = ['Teacher band', 'Teacher icon', 'Teacher head'];
    solo.forEach(([n, p, d], i) => {
      T(s, `Solo ${i + 1}`, [{ text: n, options: { bold: true, fontSize: 10, charSpacing: 2, color: INK, breakLine: true } }, { text: p, options: { bold: true, fontSize: 17, color: RUST, breakLine: true } }, { text: d, options: { fontSize: 11, color: INK } }], { x: 3.75 + i * 1.9, y: 4.14, w: 1.8, h: 0.98, valign: 'middle' });
      tg.push(`Solo ${i + 1}`);
    });
    s.addNotes(`COMMERCIAL MODEL: THE PLANS.

"Every plan includes the same four things: the register, the shared Quran page, home practice and parent updates. What changes is the size.
Starter is 69 pounds a month: five teachers, 150 pupils, 375 live hours. That is 46 pence a pupil when the plan is full.
Pro is 179 pounds: 15 teachers, 450 pupils, 1,125 live hours. About 40 pence a pupil.
Enterprise starts from 349 pounds: 30 teachers, 900 pupils, 2,250 live hours.
An individual teacher has their own plans. Free, for five pupils. Go, 4.99 pounds a month, for ten. Plus, 14.99 pounds a month, for thirty."

A school shares its pupils and live hours across all its teachers. Only online lessons use live hours; lessons in the madrasa, homework and a parent listening in use none.
These are the prices we plan to test. No school has paid yet.
Check before you present: the market research document lists the individual plans in US dollars (US$4.99 and US$14.99) and calls the top one Individual Pro. The slide uses pounds and the names Free, Go and Plus, as the team asked.
Enterprise per pupil: £349 divided by 900 pupils is about 39p at the starting price.
Source: revised UK market research, pricing section.`);
    builds.push({ groups: [['Includes'], ...g, tg] });
  }

  // ───────────── 6  How we make money
  {
    const s = slide(true, 'How we make money');
    logo(s, true);
    const g = [];
    const money = [
      ['LuRepeat', 'Madrasas and teachers pay a **monthly subscription**. Families pay us nothing.'],
      ['LuServer', 'Hosting for live lessons is budgeted at **£100 a month** for all schools together.'],
      ['LuTarget', 'Staff and support costs come next. **The pilot will give us those numbers.**'],
    ];
    for (let i = 0; i < money.length; i++) g.push(await row(s, `Money ${i + 1}`, money[i][0], true, 0.6, 1.5 + i * 1.1, 5.3, money[i][1], { h: 0.84, size: 13.5 }));
    s.addShape(pres.ShapeType.roundRect, { x: 6.35, y: 1.3, w: 3.05, h: 3.55, rectRadius: 0.14, fill: { color: WHITE }, line: { type: 'none' }, objectName: 'Break-even card' });
    T(s, 'Break-even label', 'BREAK-EVEN ON HOSTING', { x: 6.35, y: 1.5, w: 3.05, h: 0.3, fontSize: 11, bold: true, charSpacing: 3, color: RUST, align: 'center' });
    T(s, 'Break-even figure', '2', { x: 6.35, y: 1.85, w: 3.05, h: 1.5, fontSize: 110, bold: true, color: INK, align: 'center', valign: 'middle' });
    T(s, 'Break-even text', [{ text: 'Starter madrasas', options: { bold: true, fontSize: 18, color: INK, breakLine: true } }, { text: 'or one Pro madrasa', options: { fontSize: 14, color: SOFT } }], { x: 6.35, y: 3.4, w: 3.05, h: 0.9, align: 'center', valign: 'middle' });
    s.addNotes(`HOW WE MAKE MONEY.

"Madrasas and teachers pay us a monthly subscription. Families pay us nothing.
Our main running cost is hosting the live lessons. We have budgeted 100 pounds a month for that, for all schools together.
So two Starter madrasas, or one Pro madrasa, cover our hosting.
Staff and support costs come on top. The pilot will give us those numbers, and then we can tell you our full break-even."

Background only, do not say it on stage:
- Hosting budget: £100 a month, modelled for up to 7,500 live teaching hours. It is a planning figure, not yet checked against a real invoice or real use.
- Starter: £69 less £5.00 hosting share and £1.24 card fee leaves £62.76.
- Pro: £179 less £15.00 hosting share and £2.89 card fee leaves £161.11.
- Card fee assumed at 1.5% plus 20p. Revenue is before VAT.
- Two Starter plans bring in £138 a month; one Pro brings in £179. Either is more than the £100 hosting budget.
This is break-even on hosting only. Support, staff, onboarding and overheads are not in it. Do not call it company break-even.`);
    builds.push({ groups: [...g, ['Break-even card', 'Break-even label', 'Break-even figure', 'Break-even text']] });
  }

  // ───────────── 7  Partnerships and growth
  {
    const s = slide(false, 'Partnerships and growth');
    logo(s, false);
    label(s, 'Partner label', 'Partnerships we want', 0.6, 1.15, 4.3, false);
    const g1 = ['Partner label'];
    const partners = [
      ['LuHandshake', '**Mosque maktabs**: introductions to three to five that would try it with a class.'],
      ['LuGraduationCap', '**Institutions**: a curriculum lead to review our practice tasks.'],
      ['LuLandmark', '**Large mosques**: their teachers’ view on whether catch-up practice fits the timetable.'],
    ];
    for (let i = 0; i < partners.length; i++) g1.push(...await row(s, `Partner ${i + 1}`, partners[i][0], false, 0.6, 1.5 + i * 0.9, 4.35, partners[i][1], { h: 0.82, size: 13, icon: 0.42 }));
    s.addShape(pres.ShapeType.line, { x: 5.15, y: 1.2, w: 0, h: 2.95, line: { color: LINE, width: 1 }, objectName: 'Divider' });
    label(s, 'Growth label', 'Growth · what we want', 5.4, 1.15, 4, false);
    const g2 = ['Divider', 'Growth label'];
    const steps = [['', 'Maktabs and madrasas start on the 90-day trial'], ['', 'Our first paying madrasas'], ['', 'Hosting paid for by subscriptions'], ['', 'Individual teachers signing up'], ['', '50 madrasas, maktabs and academies']];
    s.addShape(pres.ShapeType.line, { x: 5.51, y: 1.73, w: 0, h: 2.2, line: { color: LINE, width: 2 }, objectName: 'Growth line' });
    g2.push('Growth line');
    const gs = [];
    steps.forEach(([when, what], i) => {
      const y = 1.48 + i * 0.55, last = i === steps.length - 1;
      s.addShape(pres.ShapeType.ellipse, { x: 5.4, y: y + 0.14, w: 0.22, h: 0.22, fill: { color: last ? RUST : INK }, line: { type: 'none' }, objectName: `Step ${i + 1} dot` });
      T(s, `Step ${i + 1} when`, when, { x: 5.8, y, w: 0.05, h: 0.05, fontSize: 13.5, bold: true, color: RUST, valign: 'middle' });
      T(s, `Step ${i + 1} what`, what, { x: 5.85, y, w: 3.55, h: 0.5, fontSize: 13.5, bold: last, color: INK, valign: 'middle' });
      gs.push([`Step ${i + 1} dot`, `Step ${i + 1} when`, `Step ${i + 1} what`]);
    });
    s.addShape(pres.ShapeType.roundRect, { x: 0.6, y: 4.3, w: 8.8, h: 0.86, rectRadius: 0.12, fill: { color: INK }, line: { type: 'none' }, objectName: 'Ask bar' });
    T(s, 'Ask text', [
      { text: 'Try Ta’allam for 90 days. ', options: { bold: true, color: WHITE } },
      { text: 'We will show you what reaches home.', options: { bold: true, color: GOLD } },
    ], { x: 0.9, y: 4.3, w: 8.2, h: 0.86, fontSize: 21, valign: 'middle' });
    s.addNotes(`PARTNERSHIPS AND GROWTH.

PARTNERSHIPS WE WANT. "We have not made these connections yet. These are the three we want.
From mosque maktabs, we want introductions to three to five that would try it with a class.
From larger teaching institutions, we want a curriculum lead to review our practice tasks.
From large mosques, we want their teachers to tell us whether catch-up practice fits the timetable."

GROWTH. "This is what we want to happen. Maktabs and madrasas start on the 90-day trial. Then our first paying madrasas. Then subscriptions pay for our hosting, and individual teachers sign up. Our goal is fifty madrasas, maktabs and academies."

OUR ASK. "Try Ta’allam for 90 days. We will show you what reaches home."

Be exact: none of these connections exists yet. We name no organisation on the slide. The 90-day trial is the team's decision of 29 November; it is not in the market research document.
The growth steps are our goals, not forecasts. "50 madrasas, maktabs and academies" was written for this slide: change it if the team has agreed a different target.
Before a pilot with real pupils: DBS checks, the DfE code of practice for out-of-school settings, and a data protection impact assessment.`);
    builds.push({ groups: [g1, g2, ...gs, ['Ask bar', 'Ask text']] });
  }

  // ───────────── 8  Live demonstration
  {
    const s = slide(true, 'Live demonstration');
    logo(s, true);
    T(s, 'Demo line', 'You are the teacher.', { x: 0.6, y: 1.05, w: 5, h: 0.6, fontSize: 30, bold: true, color: WHITE, valign: 'middle' });
    const g = [];
    const steps = [
      ['LuClipboardCheck', '**Take the register** and fix a mistake.'],
      ['LuPencilLine', '**Mark the word** a pupil misread.'],
      ['LuSend', '**Approve the update** to the parent.'],
      ['LuSmartphone', '**See it arrive** on the parent’s phone.'],
    ];
    for (let i = 0; i < steps.length; i++) g.push(await row(s, `Demo ${i + 1}`, steps[i][0], true, 0.6, 1.85 + i * 0.68, 3.3, steps[i][1], { h: 0.6, size: 14, icon: 0.4 }));
    const iw = 3.25;
    s.addImage({ path: IMG('teacher-register.png'), x: 4.1, y: 1.5, w: iw, h: iw * 1106 / 1400, altText: 'The teacher’s register with Ahmed’s attendance', objectName: 'Register screen' });
    const ph = 3.9;
    s.addImage({ path: IMG('cut-parent-home.png'), x: 7.6, y: 1.2, w: ph * 624 / 1300, h: ph, altText: 'Parent phone with the teacher’s update', objectName: 'Parent phone' });
    T(s, 'Close line', rich('We are not replacing the mosque. **We are extending its reach.**', WHITE, GOLD, 17), { x: 0.6, y: 4.6, w: 6.8, h: 0.5, valign: 'middle' });
    s.addNotes(`LIVE DEMONSTRATION. The judge drives; you talk.

Before you walk on: teacher device signed in and on Today. Parent phone open on the home screen of the demo pupil (Ahmed, a made-up pupil in the demo data). Check his attendance value and have a draft update ready.

1. Hand over the teacher device. "You are the teacher. Take the register. One entry is wrong: this pupil arrived late. Could you fix it?" (Point to Ahmed's row.) "One tap, and the earlier entry stays in the history."
2. "Now open the Quran page and tap a word the pupil misread." "That mark is saved against the exact word. It will be there in the next lesson and in practice at home."
3. "Now tell the parent how the lesson went. Open Updates, read the note and approve it." "Nothing reaches a parent until a teacher approves it."
4. Hold up the parent phone. "There it is. She can read it in full, in simple words, or have it read aloud."

Close: "We are not replacing the mosque. We are extending its reach."

Rehearse step 2 on the device you will use. If marking a word in person is slow to reach, skip it on stage and keep the other three steps.
If anything breaks, do not debug on stage. Point at the register and the phone on this slide and tell the same steps.
Do not promise: AI tajweed detection, lesson recording, payments, or a finished verification process. Every person shown is made up.`);
    builds.push({ groups: [['Demo line'], ['Register screen', 'Parent phone'], ...g, ['Close line']] });
  }

  // ───────────── 9  Ta'allam, all together
  {
    const s = slide(false, 'Ta’allam');
    logo(s, false);
    const tiles = [
      ['LuSchool', 'For **madrasas, maktabs and mosques**'],
      ['LuUserRound', 'And **individual teachers**, free to start'],
      ['LuLayers', '**One pupil record** from madrasa to home'],
      ['LuShieldCheck', '**The teacher approves** every update'],
      ['LuWallet', 'From **46p a pupil** a month'],
    ];
    const g = [];
    const pos = (i) => ({ x: 0.6 + (i % 3) * 2.98, y: 1.25 + Math.floor(i / 3) * 1.9 });
    for (let i = 0; i < tiles.length; i++) {
      const { x, y } = pos(i), n = `Tile ${i + 1}`;
      s.addShape(pres.ShapeType.roundRect, { x, y, w: 2.84, h: 1.74, rectRadius: 0.12, fill: { color: PANEL }, line: { type: 'none' }, objectName: `${n} card` });
      s.addImage({ data: await icon(tiles[i][0], HEX.ink), x: x + 0.24, y: y + 0.24, w: 0.46, h: 0.46, altText: '', objectName: `${n} icon` });
      T(s, n, rich(tiles[i][1], INK, RUST, 15.5), { x: x + 0.24, y: y + 0.82, w: 2.4, h: 0.8, valign: 'top' });
      g.push([`${n} card`, `${n} icon`, n]);
    }
    const { x, y } = pos(5);
    s.addShape(pres.ShapeType.roundRect, { x, y, w: 2.84, h: 1.74, rectRadius: 0.12, fill: { color: INK }, line: { type: 'none' }, objectName: 'Ask card' });
    T(s, 'Ask tile', [
      { text: 'Try Ta’allam for 90 days.', options: { bold: true, fontSize: 17, color: WHITE, breakLine: true } },
      { text: 'We will show you what reaches home.', options: { bold: true, fontSize: 13.5, color: GOLD } },
    ], { x: x + 0.24, y, w: 2.4, h: 1.74, valign: 'middle' });
    g.push(['Ask card', 'Ask tile']);
    s.addNotes(`ALL TOGETHER. Leave this slide up for questions.

"That is Ta'allam. For madrasas, maktabs and mosques, and for individual teachers, who can start free. One pupil record from the madrasa to the home. The teacher approves every update. From 46 pence a pupil a month.
Try Ta’allam for 90 days, and we will show you what reaches home."`);
    builds.push({ groups: g });
  }

  // ───────────── 10  Closing hadith
  {
    const s = pres.addSlide({ masterName: 'BLACK' });
    s.addShape(pres.ShapeType.ellipse, { x: 4.55, y: 0.6, w: 0.9, h: 0.9, fill: { color: WHITE }, line: { type: 'none' }, objectName: 'Close logo tile' });
    s.addImage({ path: IMG('logo.png'), x: 4.65, y: 0.7, w: 0.7, h: 0.7, altText: 'Ta’allam logo', objectName: 'Close logo' });
    T(s, 'Hadith text', '“The best among you are those who learn the Qur’an and teach it.”', { x: 1.0, y: 1.75, w: 8.0, h: 1.7, fontSize: 34, bold: true, color: WHITE, align: 'center', valign: 'middle' });
    s.addShape(pres.ShapeType.line, { x: 4.6, y: 3.62, w: 0.8, h: 0, line: { color: WHITE, width: 1.5 }, objectName: 'Hadith rule' });
    T(s, 'Hadith source', [
      { text: 'The Prophet Muhammad, peace be upon him', options: { fontSize: 15, color: WHITE, breakLine: true } },
      { text: 'Sahih al-Bukhari 5027', options: { fontSize: 12, color: GREY } },
    ], { x: 1.0, y: 3.75, w: 8.0, h: 0.7, align: 'center', valign: 'middle' });
    T(s, 'Thanks', 'Thank you. JazakAllahu khayran.', { x: 1.0, y: 4.7, w: 8.0, h: 0.4, fontSize: 14, color: GREY, align: 'center', valign: 'middle' });
    s.addNotes(`CLOSING.

"We want to leave you with this. The Prophet, peace be upon him, said: the best among you are those who learn the Qur'an and teach it. That is who Ta'allam is for. Thank you."

Leave this slide up for questions.
The wording is the published English translation of Sahih al-Bukhari 5027, narrated by Uthman ibn Affan. Have someone on the team who knows the hadith confirm the wording and the reference before you present. It was not translated or written by an AI.
Source: https://sunnah.com/bukhari:5027`);
    builds.push({ hideTitle: true, groups: [['Hadith text'], ['Hadith rule', 'Hadith source'], ['Thanks']] });
  }

  // ───────────── write, theme, then add motion
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  if (process.env.NO_ANIM) return console.log('wrote (no animation)', OUT);
  const zip = await JSZip.loadAsync(fs.readFileSync(OUT));
  for (let i = 0; i < builds.length; i++) {
    const f = `ppt/slides/slide${i + 1}.xml`;
    let xml = await zip.file(f).async('string');
    xml = xml.replace('</p:sld>', timingXml(xml, builds[i].groups) + '</p:sld>');
    zip.file(f, xml);
  }
  fs.writeFileSync(OUT, await zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' }));
  console.log('wrote', OUT);
})().catch((e) => { console.error(e); process.exit(1); });

// Each group fades in after the one before it; slides cross-fade.
function timingXml(xml, groups) {
  const idOf = (name) => {
    const esc = name.replace(/&/g, '&amp;').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const m = xml.match(new RegExp(`<p:cNvPr id="(\\d+)" name="${esc}"`));
    if (!m) throw new Error('no shape named ' + name);
    return m[1];
  };
  let id = 3;
  const DUR = 400, GAP = 220;
  let delay = 250;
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
