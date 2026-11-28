import { useRef, useState } from 'react';
import { m, useMotionValueEvent, useScroll, useSpring, useTransform } from 'motion/react';
import { useInView } from '../bits';
import { Shot } from './shots';
import type { ShotKey } from './shots';

export type Chapter = { id: string; when: string; headline: string; text: string; shots: readonly ShotKey[] };

export const CHAPTERS: Chapter[] = [
  {
    id: 'sat',
    when: 'Saturday, at the mosque',
    headline: 'She taps the words he stumbles on.',
    text: 'Ustadha Amina hears Ahmed read At-Tariq. Each tap marks the exact word and goes into his record.',
    shots: ['mosque'],
  },
  {
    id: 'home',
    when: 'Sunday to Tuesday, at home',
    headline: 'One page, one button, and the words she marked.',
    text: 'On the days without mosque, Ahmed reads today’s task and goes over the words he found hard.',
    shots: ['home'],
  },
  {
    id: 'call',
    when: 'Wednesday, a call at home',
    headline: 'Same page on both screens.',
    text: 'She calls. He sees her; she only hears him. When she taps a word, it shows on his page straight away.',
    shots: ['callTeacher', 'callPupil'],
  },
  {
    id: 'after',
    when: 'Wednesday, after the call',
    headline: 'The update is drafted. She reads it and sends it.',
    text: 'Ahmed is marked present and a short note for his mum is ready. Nothing reaches a parent until the teacher approves it.',
    shots: ['update'],
  },
  {
    id: 'next-year',
    when: 'Next September, a new teacher',
    headline: 'New teacher, same record.',
    text: 'Every mark, task and note is there on the first day, because the record belongs to Ahmed, not to his teacher.',
    shots: ['record'],
  },
];

const NOTE = 'Screens captured from the working prototype. The pupils are made up.';

function Text({ c, n }: { c: Chapter; n: number }) {
  return (
    <div className="chapter-text">
      <p className="chapter-when"><span aria-hidden="true">{n}</span>{c.when}</p>
      <h3 id={`${c.id}-h`}>{c.headline}</h3>
      <p className="chapter-body">{c.text}</p>
    </div>
  );
}

/** Narrow screens and reduced motion: each chapter shows its own screen, flat. */
function InlineChapter({ c, n }: { c: Chapter; n: number }) {
  const [ref, inView] = useInView<HTMLElement>({ threshold: 0, margin: '0px 0px -10% 0px' });
  return (
    <article ref={ref} id={c.id} className={`chapter rv${inView ? ' in' : ''}`} aria-labelledby={`${c.id}-h`}>
      <Text c={c} n={n} />
      <Shot shots={c.shots} />
    </article>
  );
}

function Inline() {
  return (
    <section className="story story-inline" id="demo" aria-label="Ahmed’s week">
      {CHAPTERS.map((c, i) => <InlineChapter key={c.id} c={c} n={i + 1} />)}
      <p className="stage-note">{NOTE}</p>
    </section>
  );
}

/** Wide screens: one pinned phone that turns on its axis between chapters and comes round showing the next screen. */
function Pinned() {
  const ref = useRef<HTMLElement>(null);
  const [idx, setIdx] = useState(0);
  const n = CHAPTERS.length;
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start start', 'end end'] });

  // Which chapter is level with the middle of the screen, as a continuous number 0..n-1.
  const raw = useTransform(scrollYProgress, (p) => {
    const el = ref.current;
    if (!el) return 0;
    const H = el.offsetHeight, vh = window.innerHeight, ch = H / n;
    return Math.min(n - 1, Math.max(0, (p * (H - vh) + vh / 2 - ch / 2) / ch));
  });
  // The phone follows the scroll through a soft spring, so a jerky wheel or trackpad still gives an even turn.
  const pos = useSpring(raw, { stiffness: 420, damping: 42, mass: 0.5 });
  // Flat while a chapter is being read, edge-on exactly at the boundary, where the screen is swapped.
  const turn = (f: number) => {
    const frac = f - Math.round(f);
    return Math.sign(frac) * Math.pow(Math.min(1, Math.abs(frac) * 2), 1.7);
  };
  const rotateY = useTransform(pos, (f) => 90 * turn(f));
  const scale = useTransform(pos, (f) => 1 - 0.06 * Math.abs(turn(f)));
  useMotionValueEvent(pos, 'change', (f) => {
    const next = Math.min(n - 1, Math.max(0, Math.round(f)));
    setIdx((cur) => (cur === next ? cur : next));
  });

  return (
    <section className="story story-pinned" id="demo" ref={ref} aria-label="Ahmed’s week">
      <div className="story-text">
        {CHAPTERS.map((c, i) => (
          <article key={c.id} id={c.id} className={`chapter${i === idx ? ' on' : ''}`} aria-labelledby={`${c.id}-h`}>
            <Text c={c} n={i + 1} />
          </article>
        ))}
      </div>
      <div className="story-stage">
        <div className="stage-3d">
          <m.div className="stage-turn" style={{ rotateY, scale }}>
            <Shot shots={CHAPTERS[idx].shots} />
          </m.div>
        </div>
        <p className="stage-dots" aria-hidden="true">
          {CHAPTERS.map((c, i) => <i key={c.id} className={i === idx ? 'on' : ''} />)}
        </p>
        <p className="stage-note">{NOTE}</p>
      </div>
    </section>
  );
}

export function Story({ pinned }: { pinned: boolean }) {
  return pinned ? <Pinned /> : <Inline />;
}
