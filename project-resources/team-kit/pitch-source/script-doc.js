const fs = require('fs');
const { Document, Packer, Paragraph, TextRun, HeadingLevel, LevelFormat, AlignmentType, BorderStyle, ShadingType, Footer, PageNumber } = require('docx');

const OUT = process.argv[2];
const RUST = '96420A', INK = '35271C', SOFT = '6B5A48', PAPER = 'FBF3E2';

const h1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const h2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(t)] });
const label = (t) => new Paragraph({ spacing: { before: 160, after: 60 }, keepNext: true, children: [new TextRun({ text: t.toUpperCase(), bold: true, size: 18, color: RUST, characterSpacing: 40 })] });
const p = (t, o = {}) => new Paragraph({ spacing: { after: 100 }, children: [new TextRun({ text: t, ...o })] });
/** What the presenter says, set apart so it can be read at a glance. */
const say = (t) => new Paragraph({
  spacing: { after: 80, line: 300 }, indent: { left: 200, right: 200 },
  shading: { type: ShadingType.CLEAR, fill: PAPER },
  border: { left: { style: BorderStyle.SINGLE, size: 18, color: RUST, space: 8 } },
  children: [new TextRun({ text: t, size: 24 })],
});
const bullet = (lead, rest) => new Paragraph({ numbering: { reference: 'bullets', level: 0 }, spacing: { after: 50 }, children: rest ? [new TextRun({ text: lead, bold: true }), new TextRun(rest)] : [new TextRun(lead)] });

const slides = [
  {
    title: 'Slide 1 — Our why', time: '30 seconds',
    screen: 'The belief as the headline. A week of seven dots: Saturday is filled in. A dark bar: “Six days. None of it reaches home.”',
    say: [
      'On Saturday a teacher hears Ahmed read at the mosque. She corrects three words.',
      'Then six days pass before she hears him again. His mum wants to help, but she does not know which three words.',
      'We believe a child’s Quran learning should not stop at the mosque door.',
    ],
    know: [
      ['Why we open like this: ', 'the brief asks for the Golden Circle. Say the belief first and the product later. Do not explain the app on this slide.'],
      ['Ahmed is made up. ', 'Every pupil, parent and teacher in the deck and the demo is fictional.'],
      ['Where the problem comes from: ', 'a secondary school teacher who is also a madrasa parent told us notes in a paper book made it hard to support practice at home.'],
      ['The three problems behind the slide: ', 'learning is interrupted between lessons, feedback is scattered, and parents cannot see what to practise.'],
    ],
  },
  {
    title: 'Slide 2 — Our solution', time: '35 seconds',
    screen: 'Three blocks: Mosque, Online, Home. A dark bar: “One pupil record.” Two phones: the pupil’s Quran page with marked words, and the parent’s home screen with the teacher’s update.',
    say: [
      'Ta’allam carries the teacher’s corrections home.',
      'At the mosque, she taps the exact words Ahmed gets wrong. Online, they read the same Quran page on a call, and her marks appear on his page. At home, he practises those words, and his mum gets an update the teacher wrote and approved.',
      'It is one pupil record. It belongs to the child, so it moves with him to any teacher.',
      'And it is built for a mosque committee to trust: only the teacher has a camera, and a parent can always listen in.',
    ],
    know: [
      ['What works today: ', 'the register, word-by-word marks in person, the shared Quran page on a live call, home practice, the teacher-approved parent update, and the pupil record. Families can also browse teaching programmes and a guardian can request a place.'],
      ['What is not built: ', 'payments, lesson recording, a process for verifying providers, and any AI. Do not promise AI tajweed checking.'],
      ['Marks are saved by word, ', 'not by page position, so they stay correct on any screen size.'],
      ['Safety rules in the app: ', 'the pupil is audio only; there is no private chat between teacher and child and no screen sharing; a parent can listen to any lesson silently; nothing is sent to a parent until the teacher approves it.'],
      ['The Quran text ', 'comes only from licensed mushaf files. It is never typed or generated.'],
      ['Built with: ', 'Flutter for the app, Supabase for data, LiveKit for calls.'],
    ],
  },
  {
    title: 'Slide 3 — Market research, market and USP', time: '70 seconds',
    screen: 'Three blocks. Research: three things people told us. Market: UK madrasas and online Quran academies. USP: “Correct once. Practise at home. Pick it up next lesson.”',
    say: [
      'Before we built anything, we asked people how they teach today. We had four conversations here at the Expo.',
      'The founder of an online Quran academy told us his teachers juggle calls, messages and recordings in different apps, and nobody is looking at the same page.',
      'A school teacher who is also a madrasa parent told us notes in a paper book never reach home, and that we should come in through the madrasa, not around it.',
      'An exhibitor from e-maktab told us the committee holds the budget, so the committee is who we have to convince.',
      'So our market is UK madrasas and online Quran academies, starting with the ones already teaching both in person and online. The committee buys. Families do not pay us.',
      'Good tools exist. Qutor has the online classroom. IlmFlow has the tracking. Ta’allam joins the whole journey: correct a word once, practise it at home, pick it up at the next lesson.',
    ],
    know: [
      ['Online Quran academy founder: ', 'reported about 500 pupils in five groups and about 2,000 taught over five years. Uses several video and messaging tools, deals with large recordings, and has no shared Quran page. Interested in a follow-up. We did not discuss price.'],
      ['Teacher and madrasa parent: ', 'paper-book notes are hard to act on at home. Mosque leaders may worry about losing physical attendance, so go through the madrasa and build trust before charging. Suggested free access at first. Interest depends on the school adopting it.'],
      ['Convert support adviser (the fourth conversation): ', 'asked us “Who cares, and so what?” and told us to fail cheaply and design it with 8 to 10 learners. Spoke about keeping teenagers engaged and making Quran learning accessible to adult converts. Offered informal advice and possible publicity.'],
      ['e-maktab exhibitor: ', 'e-maktab provides registers, fees, communications and a parent portal for madrasas. Committee budget approval is a barrier. We discussed showing a demo. No agreement.'],
      ['The quotes on the slide ', 'are our notes of what each person said, not word-for-word. Say “they told us”.'],
      ['All figures from interviews ', 'are what the person told us. We have not checked them.'],
      ['If asked how big the market is: ', 'there is no official register of UK madrasas. The 2021 Census counts 3.9 million Muslims in England and Wales, 6.5% of the population. That is a population, not a customer count.'],
      ['If asked about other competitors: ', 'Quraniya and SAHAB AI overlap with online teaching. IBEAMS and IlmFlow overlap with madrasa administration. Tarteel does AI mistake detection. Free tools such as Zoom and WhatsApp are the real alternative today.'],
      ['Honest limit: ', 'four exploratory conversations. Nobody has paid and there is no pilot yet.'],
    ],
  },
  {
    title: 'Slide 4 — Commercial model', time: '40 seconds',
    screen: 'Three steps left to right. Pick a plan. Share one pool. A large circle: “46p per pupil a month.” A dark bar with the 1% example.',
    say: [
      'The madrasa pays, not the family.',
      'Step one: the committee picks a monthly plan. Starter is 69 pounds. Pro is 179. Enterprise starts from 349.',
      'Step two: the whole school shares one pool. On Starter that is five teachers, 150 pupils and 375 live hours for online lessons. Lessons at the mosque use none of those hours.',
      'So a full Starter plan costs 46 pence per pupil a month.',
      'To put that in context: a madrasa with 450 pupils paying 40 pounds a month would spend about one per cent of its fees on our Pro plan.',
      'These are the prices we plan to test. No school has paid yet.',
    ],
    know: [
      ['Starter £69: ', '5 teachers, 150 pupils, 375 live hours a month.'],
      ['Pro £179: ', '15 teachers, 450 pupils, 1,125 live hours. About 40p per pupil when full.'],
      ['Enterprise from £349: ', '30 teachers, 900 pupils, 2,250 live hours at the starting price.'],
      ['A teacher on their own: ', 'Free with 5 pupils and 7.5 live hours. Go is US$4.99 with 10 pupils and 28 hours. Individual Pro is US$14.99 with 30 pupils and 90 hours.'],
      ['What uses live hours: ', 'only online lessons. The register, homework, reading at the mosque and a parent listening in use none. Each plan works out at 2.5 live hours per pupil.'],
      ['The 1% example: ', 'Luton Central Mosque advertises £40 per weekday pupil a month. 450 pupils at that fee is £18,000 a month, and Pro is £179. It is an illustration. A weekend maktab can have a much smaller budget.'],
      ['Other published prices: ', 'IBEAMS charges £15, £30 or £60 a month. IlmFlow charges 25p per active pupil with a £15 minimum.'],
      ['Our costs: ', 'we have planned for about £100 a month for live lessons. That figure has not been checked against real use.'],
      ['Teaching fees ', 'on provider profiles are set by the provider and are separate from our subscription. The prototype takes no payments.'],
    ],
  },
  {
    title: 'Slide 5 — Partnerships and growth', time: '35 seconds',
    screen: 'Left block: the three partnerships we are building and what each gives us. Right block: Now, Year 1, Year 3, Year 5. A dark bar: “Our ask: one madrasa, one class, four weeks.”',
    say: [
      'We grow through the communities that already teach.',
      'We are building three relationships. e-maktab makes management software for madrasas and can introduce us to the madrasas that use it. An online Quran academy can give us our first pilot class. A convert support adviser is advising us now and has offered to promote us at launch.',
      'These are conversations today, not signed partnerships.',
      'In year one, one class, then our first paying madrasas. By year three, 100 UK madrasas. By year five, we want Ta’allam to be the record every pupil carries from teacher to teacher, in the UK and abroad.',
      'Our ask is simple. One madrasa, one class, four weeks. If you can introduce us to a headteacher who can decide, that is what we need today.',
    ],
    know: [
      ['What the pilot measures: ', 'first we time how the teacher does the register and parent updates today. Then the class does the same with Ta’allam. We ask parents whether they knew what to practise, and we ask the committee whether it would carry on at the listed price.'],
      ['Before any pilot with real pupils: ', 'DBS checks, the Department for Education’s code of practice for out-of-school settings, and a data protection impact assessment under the ICO Children’s Code. None of these is done yet.'],
      ['e-maktab: ', 'the exhibitor was interested in a demo and we talked about introductions and possible integration. Nothing is agreed.'],
      ['The growth numbers: ', '“100 UK madrasas” and “UK and abroad” are goals, not forecasts. 100 madrasas on Starter would be £6,900 a month.'],
      ['Other madrasas worth approaching: ', 'Safar Academy publishes a list of branches. East London Mosque runs an evening madrasah. Edinburgh Central Mosque offers hifz online and in person.'],
      ['We have not measured any time saving. ', 'Do not claim one.'],
    ],
  },
  {
    title: 'Slide 6 — Live demonstration', time: '90 seconds',
    screen: 'Three steps on the left. The teacher’s register in the middle. The parent’s phone on the right. The closing line along the bottom.',
    say: [
      'Hand the teacher device to a judge. “You are Ahmed’s teacher. His attendance is wrong: he arrived late. Could you correct it?”',
      'While the judge changes it: “One tap. The earlier entry stays in the history, so another teacher can see what happened.”',
      '“Now tell his mum how the lesson went.” The judge opens Updates, reads the teacher’s note and approves it. “Nothing reaches a parent until a teacher approves it.”',
      'Hold up the parent’s phone. “There it is. She can read it in full, in simple words, or have it read aloud.” Tap Simple, then Listen.',
      'Close: “We are not replacing the mosque. We are extending its reach.”',
    ],
    know: [
      ['Before you walk on: ', 'teacher device signed in and on Today. Parent phone open on Ahmed’s home screen. Both showing the same child.'],
      ['Check Ahmed’s attendance value first. ', 'Match your opening line to what is on the screen: if he shows Absent, say he was late; if Present, say he arrived late.'],
      ['Have a draft update ready ', 'for Ahmed’s guardian, and restore it after every rehearsal.'],
      ['If anything breaks: ', 'do not debug on stage. Say “this is a weekend prototype”, point at the register and the phone on the slide, and tell the same three steps.'],
      ['Let the judge do the tapping. ', 'Leave pauses. The point is that a stranger can use it without help.'],
      ['Do not show or promise: ', 'AI tajweed detection, lesson recording, payments, or a finished verification process.'],
    ],
  },
  {
    title: 'Slide 7 — All together', time: 'Leave it up for questions',
    screen: 'The five blocks from the bottom rail open into one grid, with the safety block and the parent’s phone.',
    say: [
      'That is Ta’allam. The correction reaches home. One pupil record across the mosque, online and home. A teacher approves every update. From 46 pence a pupil.',
      'And our ask: one madrasa, one class, four weeks.',
    ],
    know: [
      ['This is a seventh slide. ', 'If the rules allow only six, delete it. The talk still ends on the demonstration.'],
    ],
  },
];

const qa = [
  ['Is anyone paying you? ', 'No. We have four exploratory conversations and a working prototype. Our next step is one class for four weeks.'],
  ['How is this different from Zoom and WhatsApp? ', 'Those carry the call and the message. They do not keep the correction. We save the exact word and bring it back in the next lesson and at home.'],
  ['How is this different from Qutor or IlmFlow? ', 'Qutor has the online classroom. IlmFlow has the tracking. We join the mosque lesson, the online lesson and home practice in one record.'],
  ['Does this take children away from the mosque? ', 'No. The madrasa is the customer and the teacher stays the same. It covers the days between lessons.'],
  ['How do you keep children safe? ', 'Only the teacher has a camera, there is no private chat, a parent can listen in, and a teacher approves every update. Before a real pilot we still need DBS checks and a data protection assessment.'],
  ['Do you use AI? ', 'No. The teacher marks the words. The Quran text comes only from licensed files.'],
  ['Can a small weekend maktab afford it? ', 'We do not know yet. That is what the pilot is for. A single teacher can start free with five pupils.'],
  ['What happens if a pupil changes teacher? ', 'The record belongs to the pupil, so every mark and note moves with them.'],
];

const children = [
  new Paragraph({ heading: HeadingLevel.TITLE, children: [new TextRun('Ta’allam pitch script')] }),
  p('Madrassah Next · five minutes · goes with Fable pitch v4.pptx', { color: SOFT }),
  p('Each slide has three parts. On screen is what the audience sees. Say is the script. Know this is the background you need to answer questions; do not read it out.', { color: INK }),
];
slides.forEach((s, i) => {
  children.push(new Paragraph({ heading: HeadingLevel.HEADING_1, pageBreakBefore: i > 0, children: [new TextRun(s.title)] }));
  children.push(p(s.time, { bold: true, color: SOFT }));
  children.push(label('On screen'));
  children.push(p(s.screen));
  children.push(label('Say'));
  s.say.forEach((t) => children.push(say(t)));
  children.push(label('Know this'));
  s.know.forEach(([a, b]) => children.push(bullet(a, b)));
});
children.push(new Paragraph({ heading: HeadingLevel.HEADING_1, pageBreakBefore: true, children: [new TextRun('Likely questions')] }));
qa.forEach(([q, a]) => {
  children.push(new Paragraph({ spacing: { before: 120, after: 40 }, keepNext: true, children: [new TextRun({ text: q, bold: true })] }));
  children.push(p(a));
});
children.push(h1('Sources'));
[
  'Team interview notes from the Expo, 28 November 2026, and the revised UK market research.',
  'Census 2021, religion in England and Wales (ONS): ons.gov.uk/peoplepopulationandcommunity/culturalidentity/religion/bulletins/religionenglandandwales/census2021',
  'Luton Central Mosque madrasa fees: lutoncentralmosque.org/services/madrassa/',
  'IBEAMS prices: ibeuk.org/pricing/     IlmFlow prices: ilmflow.co.uk',
  'Qutor: qutor.com/faqs     e-maktab: e-maktab.co.uk',
  'Madrassah Next track brief: mosqueexpo.com/hackathon/madrassah-next/',
  'DfE code of practice for out-of-school settings: gov.uk/government/publications/keeping-children-safe-in-out-of-school-settings-code-of-practice',
].forEach((t) => children.push(bullet(t)));

const doc = new Document({
  creator: 'Ta’allam team',
  title: 'Ta’allam pitch script',
  styles: {
    default: {
      document: { run: { font: 'Arial', size: 22, color: INK } },
      title: { run: { font: 'Arial', size: 44, bold: true, color: INK }, paragraph: { spacing: { before: 0, after: 80 }, keepNext: true } },
      heading1: { run: { font: 'Arial', size: 30, bold: true, color: INK }, paragraph: { spacing: { before: 360, after: 40 }, keepNext: true } },
      heading2: { run: { font: 'Arial', size: 24, bold: true, color: INK }, paragraph: { spacing: { before: 200, after: 80 }, keepNext: true } },
    },
  },
  numbering: { config: [{ reference: 'bullets', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 400, hanging: 240 } } } }] }] },
  sections: [{
    properties: { page: { margin: { top: 1200, bottom: 1200, left: 1300, right: 1300 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.RIGHT, children: [new TextRun({ children: [PageNumber.CURRENT], size: 18, color: SOFT })] })] }) },
    children,
  }],
});
Packer.toBuffer(doc).then((b) => { fs.writeFileSync(OUT, b); console.log('wrote', OUT); });
