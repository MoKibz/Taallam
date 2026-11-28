import { useEffect, useMemo, useState } from 'react';
import { Flag, Headphones, Mic, Pause, Play, Video } from 'lucide-react';
import { QuranSheet, wordCentre } from './quran';
import { Avatar, TEACHER, useInView, usePrefersReducedMotion } from './bits';

// A scripted lesson: the teacher taps three words on page 591 and each mark
// reaches the pupil's phone a beat later. Marks are kept by word ID, as in the app.
const SCRIPT = [
  { id: '86:4:3', type: 'Tajweed' },
  { id: '86:9:2', type: 'Pronunciation' },
  { id: '86:11:3', type: 'Tajweed' },
] as const;

type State = {
  cursor: { x: number; y: number; shown: boolean; pressed: boolean };
  chip: { id: string; type: string } | null;
  teacher: Set<string>;
  pupil: Set<string>;
  last: { id: string; type: string } | null;
};

const REST = { x: 82, y: 78 };
const initial: State = {
  cursor: { ...REST, shown: false, pressed: false },
  chip: null,
  teacher: new Set(),
  pupil: new Set(),
  last: null,
};
const finished: State = {
  ...initial,
  teacher: new Set(SCRIPT.map((s) => s.id)),
  pupil: new Set(SCRIPT.map((s) => s.id)),
};

type Step = { wait: number; apply: (s: State) => State };

function buildSteps(): Step[] {
  const steps: Step[] = [{ wait: 900, apply: (s) => ({ ...s, cursor: { ...s.cursor, shown: true } }) }];
  for (const w of SCRIPT) {
    const c = wordCentre(w.id);
    steps.push(
      { wait: 700, apply: (s) => ({ ...s, cursor: { ...s.cursor, x: c.x, y: c.y } }) },
      { wait: 850, apply: (s) => ({ ...s, cursor: { ...s.cursor, pressed: true } }) },
      {
        wait: 160,
        apply: (s) => ({
          ...s,
          cursor: { ...s.cursor, pressed: false },
          chip: { id: w.id, type: w.type },
          teacher: new Set(s.teacher).add(w.id),
        }),
      },
      { wait: 650, apply: (s) => ({ ...s, pupil: new Set(s.pupil).add(w.id), last: { id: w.id, type: w.type } }) },
      { wait: 700, apply: (s) => ({ ...s, chip: null }) },
    );
  }
  steps.push(
    { wait: 600, apply: (s) => ({ ...s, cursor: { ...s.cursor, ...REST } }) },
    { wait: 500, apply: (s) => ({ ...s, cursor: { ...s.cursor, shown: false } }) },
    { wait: 3600, apply: (s) => ({ ...s, teacher: new Set(), pupil: new Set(), last: null }) },
  );
  return steps;
}

export function LiveDemo() {
  const reduced = usePrefersReducedMotion();
  const [ref, inView] = useInView<HTMLDivElement>({ once: false, margin: '0px', threshold: 0.25 });
  const [paused, setPaused] = useState(false);
  const steps = useMemo(buildSteps, []);
  const [i, setI] = useState(0);
  const [st, setSt] = useState<State>(initial);
  const running = !reduced && !paused && inView;

  useEffect(() => {
    if (!running) return;
    const t = window.setTimeout(() => {
      setSt((s) => steps[i].apply(s));
      setI((n) => (n + 1) % steps.length);
    }, steps[i].wait);
    return () => window.clearTimeout(t);
  }, [i, running, steps]);

  const view = reduced ? finished : st;
  const chipPos = view.chip ? wordCentre(view.chip.id) : null;
  const caption = reduced
    ? 'Three marks, each saved by word to Ahmed’s record.'
    : view.last
      ? `At-Tariq, ayah ${view.last.id.split(':')[1]} · ${view.last.type} · saved to Ahmed’s record`
      : 'Ahmed reads. Ustadha Amina listens and taps the words to go over.';

  return (
    <div className="demo" ref={ref}>
      <div className="demo-stage" role="img" aria-label="Animated example. On the teacher's phone, Ustadha Amina taps three words on the Quran page and picks a mistake type. A moment later an outline appears on the same three words on Ahmed's phone.">
        {/* Teacher */}
        <figure className="phone phone-teacher" aria-hidden="true">
          <div className="screen">
            <div className="p-status"><span>16:30</span><i /></div>
            <div className="p-head">
              <Avatar kind="car" size="s" />
              <div className="p-head-text">
                <b>Ahmed</b>
                <span>At-Tariq · ayah 1–17</span>
              </div>
              <span className="p-live"><span className="dot" />Live</span>
            </div>
            <div className="p-flags">
              <span className="p-flag gold"><Headphones size={10} />Parent listening</span>
              <span className="p-flag"><Video size={10} />Your camera</span>
            </div>
            <div className="p-page">
              <QuranSheet label="" marks={SCRIPT.map((w) => ({ id: w.id, on: view.teacher.has(w.id) }))}>
                <span
                  className={`touch${view.cursor.shown ? ' shown' : ''}${view.cursor.pressed ? ' pressed' : ''}`}
                  style={{ left: `${view.cursor.x}%`, top: `${view.cursor.y}%` }}
                />
                {chipPos && view.chip && (
                  <span key={view.chip.id} className="mark-chip" style={{ left: `${chipPos.x}%`, top: `${chipPos.y}%` }}>
                    <Flag size={9} />
                    {view.chip.type}
                  </span>
                )}
              </QuranSheet>
            </div>
            <div className="p-foot">
              <span className="p-count">{view.teacher.size === 0 ? 'No marks yet' : view.teacher.size === 1 ? '1 mark' : `${view.teacher.size} marks`}</span>
              <span className="p-end">End lesson</span>
            </div>
          </div>
          <figcaption>Teacher</figcaption>
        </figure>

        {/* Pupil */}
        <figure className="phone phone-pupil" aria-hidden="true">
          <div className="screen">
            <div className="p-status"><span>16:30</span><i /></div>
            <div className="p-head">
              <span className="p-video">
                <span className="face">A</span>
              </span>
              <div className="p-head-text">
                <b>{TEACHER}</b>
                <span>On camera</span>
              </div>
            </div>
            <div className="p-flags">
              <span className="p-flag"><Mic size={10} />Audio only</span>
            </div>
            <div className="p-page">
              <QuranSheet label="" marks={SCRIPT.map((w) => ({ id: w.id, on: view.pupil.has(w.id) }))} />
            </div>
            <div className="p-foot">
              <span className="p-count">{view.pupil.size === 0 ? 'Read when ready' : `${view.pupil.size} to go over`}</span>
            </div>
          </div>
          <figcaption>Pupil</figcaption>
        </figure>
      </div>

      <div className="demo-bar">
        <p className="demo-caption">{caption}</p>
        {!reduced && (
          <button type="button" className="demo-toggle" onClick={() => setPaused((p) => !p)} aria-pressed={paused}>
            {paused ? <Play size={14} aria-hidden="true" /> : <Pause size={14} aria-hidden="true" />}
            {paused ? 'Play' : 'Pause'}
          </button>
        )}
      </div>
    </div>
  );
}
