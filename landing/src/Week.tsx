import { useEffect, useState } from 'react';
import { useInView, usePrefersReducedMotion } from './bits';

const DAYS = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'] as const;

/** Ahmed’s week told in five short lines. Each line lights up the days it is about. */
const STEPS = [
  'On Saturday, Ahmed reads to Ustadha Amina at the mosque.',
  'Then six days pass before she hears him again.',
  'With Ta’allam, he reads at home and goes over the words she marked.',
  'On Wednesday she calls, and hears him read.',
  'By next Saturday, she already knows how his week went.',
] as const;
const STEP_MS = 1700;

/** What a day shows once the story has reached `step`. */
function dayAt(i: number, step: number): { kind: 'mosque' | 'home' | 'call' | 'empty'; word: string } {
  if (i === 0) return { kind: 'mosque', word: 'Mosque' };
  if (i === 4) return step >= 3 ? { kind: 'call', word: 'Call' } : { kind: 'empty', word: '' };
  return step >= 2 ? { kind: 'home', word: 'Home' } : { kind: 'empty', word: '' };
}

/** The point of the product as a very short story: one week, first with only the mosque day, then filled in. */
export function Week() {
  const reduced = usePrefersReducedMotion();
  const [ref, inView] = useInView<HTMLElement>({ threshold: 0, margin: '0px 0px -10% 0px' });
  const [row, playing] = useInView<HTMLOListElement>({ threshold: 1 }); // the story starts once the whole row of days is on screen
  const [step, setStep] = useState(0);
  const last = STEPS.length - 1;
  const shown = reduced ? last : step;

  useEffect(() => {
    if (!playing || reduced || step >= last) return;
    const id = window.setTimeout(() => setStep((s) => s + 1), step === 0 ? 1100 : STEP_MS);
    return () => window.clearTimeout(id);
  }, [playing, reduced, step, last]);

  return (
    <section ref={ref} className={`week${inView ? ' in' : ''}`} aria-labelledby="week-title">
      <h2 id="week-title">One lesson a week is a long gap.</h2>
      <div className="wk-story">
        <ol ref={row} className={`wk-days wk-step-${shown}`} aria-hidden="true">
          {DAYS.map((day, i) => {
            const d = dayAt(i, shown);
            return (
              <li key={day} className={`wk-cell wk-${d.kind}`} style={{ ['--i' as string]: i }}>
                <span className="wk-dot"><span key={d.word}>{d.word}</span></span>
                <span className="wk-day">{day}</span>
              </li>
            );
          })}
        </ol>
        {reduced ? (
          <ol className="wk-lines">
            {STEPS.map((line) => <li key={line}>{line}</li>)}
          </ol>
        ) : (
          <>
            <p className="wk-line" aria-hidden="true"><span key={shown}>{STEPS[shown]}</span></p>
            <p className="sr-only">{STEPS.join(' ')}</p>
            <div className="wk-controls">
              <span className="wk-progress" aria-hidden="true">
                {STEPS.map((line, i) => <i key={line} className={i === shown ? 'on' : i < shown ? 'done' : ''} />)}
              </span>
              <button type="button" className="wk-replay" onClick={() => setStep(0)} disabled={shown < last}>
                Play again
              </button>
            </div>
          </>
        )}
      </div>
    </section>
  );
}
