const fs = require('fs');
const { Document, Packer, Paragraph, TextRun, AlignmentType, PageOrientation, BorderStyle, TabStopType } = require('docx');

const OUT = process.argv[2];
const RUST = '96420A', INK = '35271C', SOFT = '6B5A48';

// **double stars** mark the words to stress. [square brackets] are stage directions, not spoken.
const cards = [
  {
    slide: 'Slide 1 · Our why', time: '30 sec',
    scores: 'Problem relevance and community value (30): a specific user and a real need',
    lines: [
      'On **Saturday** a teacher hears **Ahmed** read at the mosque.',
      'She corrects **three words**.',
      'Then **six days** pass. His mum wants to help, but she does not know **which three words**.',
      'A teacher who is also a madrasa parent told us exactly this: notes in a **paper book never reach home**.',
      'We believe a child’s Quran learning should **not stop at the mosque door**.',
    ],
    cue: 'Pause. Then next slide.',
  },
  {
    slide: 'Slide 2 · Our solution', time: '35 sec',
    scores: 'Community value (30) and trust (15): a credible improvement that fits the setting',
    lines: [
      'Ta’allam **carries the teacher’s corrections home**.',
      'At the **mosque**, she taps the **exact words** Ahmed gets wrong.',
      '**Online**, they read the **same Quran page** on a call.',
      'At **home**, he practises those words, and his mum gets an update **the teacher wrote**.',
      '**One pupil record.** It moves with the child to any teacher.',
      '**Only the teacher has a camera**, and a parent can **always listen in**.',
    ],
    cue: 'Next slide.',
  },
  {
    slide: 'Slide 3 · Market research (part 1 of 2)', time: '35 sec',
    scores: 'Problem relevance (30): the need is real, in the words of the people who have it',
    lines: [
      'Before we built anything, we **asked the people who teach**. Four conversations, here at the Expo.',
      'An **online Quran academy founder**: his teachers juggle calls, messages and recordings in **different apps**. Nobody is looking at the **same page**.',
      'A **teacher and madrasa parent**: come in **through the madrasa**, not around it.',
      'An **e-maktab exhibitor**: the **committee holds the budget**.',
      'A **convert support adviser**: “**Who cares, and so what?** Build it with the learners.”',
    ],
    cue: 'Stay on this slide.',
  },
  {
    slide: 'Slide 3 · Market and USP (part 2 of 2)', time: '30 sec',
    scores: 'Community value (30): who it is for and why it is different',
    lines: [
      'So our market is **UK madrasas and online Quran academies**.',
      'The **committee buys**. Families **do not pay us**.',
      'Good tools exist. **Qutor** has the online classroom. **IlmFlow** has the tracking.',
      'Ta’allam joins the **whole journey**:',
      '**Correct once. Practise at home. Pick it up next lesson.**',
    ],
    cue: 'Next slide.',
  },
  {
    slide: 'Slide 4 · Commercial model', time: '35 sec',
    scores: 'Pilot readiness (10) and community value (30): a madrasa could afford to start',
    lines: [
      'The **madrasa pays**, not the family.',
      'Step one: the committee **picks a monthly plan**. Starter is **69 pounds**.',
      'Step two: the whole school **shares one pool**: five teachers, 150 pupils, 375 online hours. Lessons **at the mosque use none**.',
      'That is **46 pence per pupil** a month.',
      'A madrasa with 450 pupils paying 40 pounds each would spend **about one per cent** of its fees on our Pro plan.',
      'These are prices **we plan to test**. No school has paid yet.',
    ],
    cue: 'Next slide.',
  },
  {
    slide: 'Slide 5 · Partnerships, growth and the pilot', time: '35 sec',
    scores: 'Pilot readiness (10): who could pilot it, how they start, what success looks like',
    lines: [
      'We grow **through the communities that already teach**: e-maktab, an online academy, a convert support adviser. **Conversations today, not signed partners.**',
      'By **year three**, 100 UK madrasas. By **year five**, the record every pupil **carries from teacher to teacher**.',
      '**Who pilots:** one madrasa, **one class, four weeks**.',
      '**How they start:** we agree safeguarding, then **time the register and parent updates** as they do them today.',
      '**Success:** the teacher **gets time back**, parents **know what to practise**, the committee **would renew**.',
    ],
    cue: 'Next slide. Pick up the two devices.',
  },
  {
    slide: 'Slide 6 · Demo: the register', time: '35 sec',
    scores: 'Working prototype (25): the core workflow end to end, easy for the user',
    lines: [
      'The track asks us to **hand teachers time back**. So **you** are the teacher.',
      '[Hand the teacher device to a judge.]',
      'Ahmed’s attendance is **wrong**. He arrived **late**. Could you **fix it**?',
      '[Let the judge tap. Do not help.]',
      '**One tap.** The earlier entry **stays in the history**, so another teacher can see what happened.',
    ],
    cue: 'Keep the judge on the device.',
  },
  {
    slide: 'Slide 6 · Demo: the message home', time: '35 sec',
    scores: 'Trust and accessibility (15): decisions stay with qualified people; families can use it',
    lines: [
      'Now tell his mum how the lesson went. Open **Updates**, read the note, and **approve it**.',
      '[The judge approves.]',
      '**Nothing reaches a parent until a teacher approves it.** The teacher decides, **not software**.',
      '[Hold up the parent phone.]',
      'There it is. She can read it **in full**, in **simple words**, or have it **read aloud**.',
      'It runs on an **ordinary phone**. The pupil is **audio only**.',
    ],
    cue: 'Take the device back.',
  },
  {
    slide: 'Slide 6 · How it is built', time: '20 sec',
    scores: 'Technical execution (20): what we built, the trade-offs and the limits',
    lines: [
      '**One app** for phone, tablet and desktop. Every mark is saved **by the exact word**, so it follows the pupil anywhere.',
      'Our **trade-off**: **no AI**. A **teacher** judges recitation. A wrong automatic correction is **worse than none**.',
      'Our **limits**: no payments, no recording, and it has **not been used by a real class yet**.',
    ],
    cue: 'Next slide.',
  },
  {
    slide: 'Slide 7 · All together', time: '10 sec',
    scores: 'Presentation (10): the result is clear, and the ask is the last thing they hear',
    lines: [
      'That is Ta’allam.',
      'The correction **reaches home**. **One pupil record.** A **teacher approves** every update.',
      'We are **not replacing the mosque**. We are **extending its reach**.',
      'Our ask: **one madrasa, one class, four weeks**.',
    ],
    cue: 'Stop. Leave this slide up for questions.',
  },
];

function runs(text, size) {
  const out = [];
  text.split(/(\*\*[^*]+\*\*)/).filter(Boolean).forEach((part) => {
    if (part.startsWith('**')) out.push(new TextRun({ text: part.slice(2, -2), bold: true, highlight: 'yellow', size }));
    else out.push(new TextRun({ text: part, size }));
  });
  return out;
}

const W = 11906, MARGIN = 620;
const children = [];
cards.forEach((c, i) => {
  children.push(new Paragraph({
    pageBreakBefore: i > 0,
    tabStops: [{ type: TabStopType.RIGHT, position: W - 2 * MARGIN }],
    spacing: { after: 20 },
    children: [
      new TextRun({ text: `CARD ${i + 1} OF ${cards.length}`, bold: true, size: 18, color: RUST, characterSpacing: 40 }),
      new TextRun({ text: `\t${c.time}`, bold: true, size: 22, color: RUST }),
    ],
  }));
  children.push(new Paragraph({ spacing: { after: 20 }, children: [new TextRun({ text: c.slide, bold: true, size: 34, color: INK })] }));
  children.push(new Paragraph({
    spacing: { after: 160 },
    border: { bottom: { style: BorderStyle.SINGLE, size: 8, color: RUST, space: 6 } },
    children: [new TextRun({ text: 'Scores  ', bold: true, size: 17, color: SOFT }), new TextRun({ text: c.scores, size: 17, color: SOFT })],
  }));
  c.lines.forEach((l) => {
    const stage = l.startsWith('[');
    children.push(new Paragraph({
      spacing: { after: 110, line: 320 },
      children: stage ? [new TextRun({ text: l.slice(1, -1), italics: true, size: 24, color: RUST })] : runs(l, 32),
    }));
  });
  children.push(new Paragraph({ spacing: { before: 100 }, alignment: AlignmentType.RIGHT, children: [new TextRun({ text: '▸ ' + c.cue, bold: true, size: 20, color: SOFT })] }));
});

const doc = new Document({
  creator: 'Ta’allam team',
  title: 'Ta’allam cue cards',
  styles: { default: { document: { run: { font: 'Arial', size: 32, color: INK } } } },
  sections: [{
    properties: { page: { size: { width: 8391, height: W, orientation: PageOrientation.LANDSCAPE }, margin: { top: MARGIN, bottom: MARGIN, left: MARGIN, right: MARGIN } } },
    children,
  }],
});
Packer.toBuffer(doc).then((b) => { fs.writeFileSync(OUT, b); console.log('wrote', OUT, cards.length, 'cards'); });
