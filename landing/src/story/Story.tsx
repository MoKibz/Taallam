import { useEffect, useRef } from 'react';
import type { ComponentType, ForwardRefExoticComponent, HTMLAttributes, RefAttributes } from 'react';
import { useInView, usePrefersReducedMotion } from '../bits';
import { PhoneCallIcon } from '../icons/phone-call';
import { ClipboardCheckIcon } from '../icons/clipboard-check';
import { CallShot, MosqueShot, PupilHomeShot, RecordShot, UpdateShot } from './shots';

type IconHandle = { startAnimation: () => void; stopAnimation: () => void };
type AnimatedIcon = ForwardRefExoticComponent<HTMLAttributes<HTMLDivElement> & { size?: number } & RefAttributes<IconHandle>>;

export type Chapter = {
  id: string;
  n: number;
  short: string;
  when: string;
  headline: string;
  text: string;
  facts: string[];
  Screen: ComponentType<{ active: boolean }>;
  Icon?: AnimatedIcon;
  /** The chapter that carries the main point gets more weight. */
  key?: boolean;
};

export const CHAPTERS: Chapter[] = [
  {
    id: 'sat',
    n: 1,
    short: 'Sat',
    when: 'Saturday, at the mosque',
    headline: 'She taps the words he stumbles on.',
    text: 'Ustadha Amina hears Ahmed read At-Tariq. On her screen, each tap marks the exact word, and it goes into his record.',
    facts: ['Works in the classroom, no call needed', 'Each mark is kept by word, not by page', 'One more tap says what kind: tajweed, pronunciation, forgot'],
    Screen: MosqueShot,
  },
  {
    id: 'home',
    n: 2,
    short: 'Home',
    when: 'Sunday to Tuesday, at home',
    headline: 'One page, one button, and the words she marked.',
    text: 'On the days without mosque, Ahmed opens the app himself. He reads today’s task and goes over the words he found hard, and only those.',
    facts: ['Practice is made from his own marks', 'The task is set by his teacher', 'He signs in with a code from his parent’s phone'],
    Screen: PupilHomeShot,
  },
  {
    id: 'call',
    n: 3,
    short: 'Wed call',
    when: 'Wednesday, 5:30 · a call at home',
    headline: 'Same page on both screens.',
    text: 'Ustadha Amina calls. He sees her; she only hears him. When she taps a word, it shows on his page straight away.',
    facts: ['Only the teacher has a camera', 'No screen sharing and no chat', 'His mum can listen in, silently'],
    Screen: CallShot,
    Icon: PhoneCallIcon,
  },
  {
    id: 'after',
    n: 4,
    short: 'After',
    when: 'Wednesday, 6:00 · after the call',
    headline: 'The register filled itself. One tap sends the update.',
    text: 'His mum listened from her phone. When the call ends, Ahmed is already marked present and a short note for her is drafted. Ustadha Amina reads it and sends it.',
    facts: ['Nothing reaches a parent until the teacher approves it', 'Standard or simple wording, and read aloud', 'A wrong entry is one tap to fix'],
    Screen: UpdateShot,
    Icon: ClipboardCheckIcon,
  },
  {
    id: 'next-year',
    n: 5,
    short: 'Next year',
    when: 'Next September · a new teacher',
    headline: 'New teacher, same record. Nothing starts again.',
    text: 'Ahmed moves up to Ustadh Yusuf’s class. Every mark, task and note from this year is there on the first day, because the record belongs to Ahmed, not to his teacher.',
    facts: ['Marks, tasks and notes are kept by pupil', 'Changing teacher hides nothing', 'His family can see it too'],
    Screen: RecordShot,
    key: true,
  },
];

function ChapterIcon({ Icon, active }: { Icon: AnimatedIcon; active: boolean }) {
  const ref = useRef<IconHandle>(null);
  const reduced = usePrefersReducedMotion();
  useEffect(() => {
    if (!active || reduced) return;
    const t = window.setTimeout(() => ref.current?.startAnimation(), 250);
    return () => window.clearTimeout(t);
  }, [active, reduced]);
  return <Icon ref={ref} size={18} className="chapter-icon" aria-hidden="true" />;
}

function ChapterText({ c, active }: { c: Chapter; active: boolean }) {
  return (
    <div className="chapter-text">
      <p className="chapter-when">
        <span className="chapter-n" aria-hidden="true">{c.n}</span>
        <span>{c.when}</span>
        {c.Icon && <ChapterIcon Icon={c.Icon} active={active} />}
      </p>
      <h3 className="chapter-headline" id={`${c.id}-h`}>
        <span className="sr-only">Chapter {c.n}. </span>
        {c.headline}
      </h3>
      <p className="chapter-body">{c.text}</p>
      <ul className="chapter-facts">
        {c.facts.map((f) => (
          <li key={f}>{f}</li>
        ))}
      </ul>
    </div>
  );
}

/** Inline layout (narrow screens and reduced motion): each chapter shows its screen under the text. */
function InlineChapter({ c }: { c: Chapter }) {
  const [ref, inView] = useInView<HTMLElement>({ once: false, threshold: 0.35 });
  return (
    <article ref={ref} id={c.id} className={`chapter chapter-inline${c.key ? ' chapter-key' : ''}`} aria-labelledby={`${c.id}-h`}>
      <ChapterText c={c} active={inView} />
      <div className="chapter-screen">
        <c.Screen active={inView} />
      </div>
    </article>
  );
}

export function Story({ sticky, activeId }: { sticky: boolean; activeId: string | null }) {
  const idx = Math.max(0, CHAPTERS.findIndex((c) => c.id === activeId));
  const inStory = CHAPTERS.some((c) => c.id === activeId);

  if (!sticky) {
    return (
      <section className="story story-inline" aria-label="Ahmed’s week">
        {CHAPTERS.map((c) => (
          <InlineChapter key={c.id} c={c} />
        ))}
        <p className="stage-note">Screens captured from the working prototype. The pupils are made up.</p>
      </section>
    );
  }

  return (
    <section className="story story-sticky" aria-label="Ahmed’s week">
      <div className="story-text">
        {CHAPTERS.map((c, i) => (
          <article key={c.id} id={c.id} aria-labelledby={`${c.id}-h`} className={`chapter${c.key ? ' chapter-key' : ''}${i === idx && inStory ? ' is-active' : ''}`}>
            <ChapterText c={c} active={inStory && i === idx} />
          </article>
        ))}
      </div>
      <div className="story-stage-col">
        <div className="story-stage">
          <div className="stage-device">
            {CHAPTERS.map((c, i) => {
              const on = i === idx;
              return (
                <div
                  key={c.id}
                  className={`stage-screen${on ? ' on' : i < idx ? ' before' : ' after'}`}
                  aria-hidden={!on}
                  inert={!on}
                >
                  <div className="stage-inner">
                    <p className="stage-label">
                      <span className="stage-steps" aria-hidden="true">
                        {CHAPTERS.map((d, j) => (
                          <i key={d.id} className={j === i ? 'on' : j < i ? 'done' : ''} />
                        ))}
                      </span>
                      <span className="stage-now"><b>{c.n}</b> {c.when}</span>
                    </p>
                    <c.Screen active={on && inStory} />
                  </div>
                </div>
              );
            })}
          </div>
          <p className="stage-note">Screens captured from the working prototype. The pupils are made up.</p>
        </div>
      </div>
    </section>
  );
}
