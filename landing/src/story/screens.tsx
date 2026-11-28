import { useEffect, useState } from 'react';
import type { ReactNode } from 'react';
import { Bell, BookOpen, Check, ClipboardList, Ellipsis, Flag, Headphones, Inbox, Phone, School, Search, Send, Volume2 } from 'lucide-react';
import { QuranSheet, WordCrop, wordCentre } from '../quran';
import { Avatar, TEACHER, usePrefersReducedMotion } from '../bits';
import { ShellChips, ShellEmpty, ShellHead, ShellNav, ShellScreen, ShellTiles } from './shell';

// Mock screens for Ahmed's week. Made-up people only. The only Quran content
// is the printed page image and crops of it; no Quran text is typed here.

export const NEW_TEACHER = 'Ustadh Yusuf';

/** The three words Ustadha Amina marks during the week (page 591). */
export const WEEK_WORDS = [
  { id: '86:4:3', type: 'Tajweed', times: 3 },
  { id: '86:9:2', type: 'Pronunciation', times: 2 },
  { id: '86:11:3', type: 'Tajweed', times: 1 },
] as const;

/**
 * Plays a short sequence each time `active` turns on and returns how many steps
 * have happened. With reduced motion it returns the final step at once.
 */
export function useSequence(active: boolean, delays: number[]): number {
  const reduced = usePrefersReducedMotion();
  const [step, setStep] = useState(0);
  useEffect(() => {
    if (reduced || !active) return;
    setStep(0);
    const timers = delays.map((d, i) => window.setTimeout(() => setStep(i + 1), d));
    return () => timers.forEach(clearTimeout);
    // delays are constant for each screen, so only `active` restarts the sequence.
  }, [active, reduced]);
  return reduced ? delays.length : step;
}

export function Tablet({ children, label }: { children: ReactNode; label: string }) {
  return (
    <div className="tablet" role="img" aria-label={label}>
      <div className="tablet-screen" aria-hidden="true">{children}</div>
    </div>
  );
}

export function PhoneFrame({ children, label }: { children: ReactNode; label: string }) {
  return (
    <div className="phone-frame" role="img" aria-label={label}>
      <div className="phone-frame-screen" aria-hidden="true">
        <div className="pf-status"><span>16:10</span><i /></div>
        {children}
      </div>
    </div>
  );
}

/* 1 · Saturday at the mosque: Today on the teacher's tablet, then the in-person lesson */
export function MosqueScreen({ active }: { active: boolean }) {
  // 1: "In person" pressed · 2: lesson opens · 3–5: three marks
  const step = useSequence(active, [800, 1300, 2300, 3400, 4500]);
  const marks = Math.max(0, step - 2);
  const marked = WEEK_WORDS.slice(0, marks);
  const last = marked[marked.length - 1];
  const pos = last ? wordCentre(last.id) : null;
  return (
    <Tablet label="Ustadha Amina's tablet. She opens an in-person lesson for Ahmed, taps words on the Quran page, and they are listed as his marks.">
      <div className="t-views">
        <div className={`t-view${step >= 2 ? ' gone' : ''}`}>
          <ShellScreen nav={<ShellNav who="teacher" active="Today" />}>
            <ShellHead who={{ initial: 'A' }} title="Today" />
            <ShellTiles
              items={[['Call', Phone], ['In person', School], ['Register', ClipboardList], ['Updates', Send]]}
              pressed={step >= 1 ? 'In person' : undefined}
            />
            <p className="t-sec">Saturday class</p>
            <ul className="sh-list">
              <li className={step >= 1 ? 'picked' : ''}><Avatar kind="car" size="s" /><span><b>Ahmed</b><small>At-Tariq · ayahs 1–17</small></span></li>
              <li><Avatar kind="kite" size="s" /><span><b>Maryam</b><small>Sabak · Al-Balad 1–10</small></span></li>
              <li><Avatar kind="rocket" size="s" /><span><b>Zayd</b><small>Reading · Al-A‘la 1–10</small></span></li>
            </ul>
          </ShellScreen>
        </div>
        <div className={`t-view${step >= 2 ? '' : ' waiting'}`}>
          <div className="lesson-line">
            <Avatar kind="car" size="s" />
            <b>Ahmed</b>
            <span className="t-chip">In person</span>
            <span className="t-btn t-btn-sm">End lesson</span>
          </div>
          <div className="t-split">
            <div className="t-page">
              <QuranSheet label="" marks={WEEK_WORDS.map((w) => ({ id: w.id, on: marked.some((m) => m.id === w.id) }))}>
                {pos && last && (
                  <span key={last.id} className="mark-chip mark-chip-px" style={{ left: `${pos.x}%`, top: `${pos.y}%` }}>
                    <Flag size={10} />
                    {last.type}
                  </span>
                )}
              </QuranSheet>
            </div>
            <div className="t-panel">
              <p className="t-sec">Marks this lesson</p>
              <ul className="t-marks">
                {WEEK_WORDS.map((w, i) => (
                  <li key={w.id} className={i < marks ? 'on' : ''}>
                    <WordCrop id={w.id} height={24} />
                    <span>{w.type}</span>
                  </li>
                ))}
              </ul>
              <p className="t-hint">Saved to Ahmed’s record as she taps.</p>
            </div>
          </div>
        </div>
      </div>
    </Tablet>
  );
}

/* 2 · Sunday to Tuesday at home: the pupil's phone */
export function PupilHomeScreen({ active }: { active: boolean }) {
  const step = useSequence(active, [400, 650, 900, 1600]);
  return (
    <PhoneFrame label="Ahmed's phone at home: today's task with a Read button, and the three words his teacher marked, to go over.">
      <ShellScreen nav={<ShellNav who="family" active="Home" />}>
        <ShellHead who={{ kind: 'car' }} title="Today" icons={[Bell, Ellipsis]} />
        <div className="mock-card">
          <span className="mock-small">Set by {TEACHER}</span>
          <b className="mock-title">At-Tariq · ayahs 1–17</b>
          <span className="mock-small">Reading · due Wednesday</span>
          <span className={`mock-read${step >= 4 ? ' pressed' : ''}`}><BookOpen size={18} />Read</span>
        </div>
        <p className="t-sec">Go over · from Saturday</p>
        <div className="go-over">
          {WEEK_WORDS.map((w, i) => (
            <span key={w.id} className={`go-word${i < step ? ' on' : ''}`}>
              <WordCrop id={w.id} height={28} />
              <small>{w.type}</small>
            </span>
          ))}
        </div>
      </ShellScreen>
    </PhoneFrame>
  );
}

/* 4 · Wednesday 6:00: the register and the parent update */
const UPDATE = {
  standard:
    'Ahmed read At-Tariq, ayahs 1–10, today. Three words to go over: two tajweed (holding the long vowels) and one pronunciation. Next lesson: ayahs 1–17. Please listen to him read once before Saturday.',
  simple: 'Ahmed read well today. He has 3 words to practise. Please listen to him read once before Saturday.',
};

export function AfterScreen({ active }: { active: boolean }) {
  // 1: register row fills · 2: draft appears · 3: approved · 4: drafts empty
  const step = useSequence(active, [500, 1300, 2800, 3900]);
  const [simple, setSimple] = useState(false);
  return (
    <Tablet label="After the call: the register already shows Ahmed present and that his mum listened. A short update for her is approved and sent, and no drafts are left.">
      <ShellScreen nav={<ShellNav who="teacher" active="Today" />}>
        <ShellHead who={{ initial: 'A' }} title="Today" />
        <ShellChips items={['All', 'Register', 'Updates']} active="All" />
        <div className="t-split t-split-even">
          <div className="t-panel">
            <div className="t-row">
              <b className="t-title">Register</b>
              <span className="t-muted">Wednesday</span>
            </div>
            <ul className="mock-register">
              <li className={step >= 1 ? 'fresh' : ''}>
                <Avatar kind="car" size="s" />
                <span>Ahmed</span>
                <em className={`st ${step >= 1 ? 'present' : 'pending'}`}>{step >= 1 ? 'Present' : 'In lesson'}</em>
                <small>{step >= 1 ? <>from the call · <Headphones size={11} /> Mum listened</> : 'call in progress'}</small>
              </li>
              <li><Avatar kind="kite" size="s" /><span>Maryam</span><em className="st present">Present</em><small>from the call</small></li>
              <li><Avatar kind="rocket" size="s" /><span>Zayd</span><em className="st late">Late</em><small>changed by you</small></li>
            </ul>
          </div>
          <div className="t-panel t-update-wrap">
            <div className="t-row">
              <b className="t-title">Updates</b>
              <ShellChips items={['Drafts', 'Sent']} active={step >= 4 ? 'Sent' : 'Drafts'} />
            </div>
            <div className="t-stack">
              <div className={`t-update${step >= 2 ? ' on' : ''}${step >= 4 ? ' done' : ''}`}>
                <span className="mock-small">To Ahmed’s mum</span>
                <div className="seg" role="group" aria-label="Wording">
                  <button type="button" tabIndex={-1} aria-pressed={!simple} onClick={() => setSimple(false)}>Standard</button>
                  <button type="button" tabIndex={-1} aria-pressed={simple} onClick={() => setSimple(true)}>Simple</button>
                </div>
                <p className={`mock-update${simple ? ' simple' : ''}`}>{simple ? UPDATE.simple : UPDATE.standard}</p>
                <div className="t-row">
                  <span className="mock-aloud"><Volume2 size={14} />Read aloud</span>
                  <span className={`t-btn t-send${step >= 3 ? ' sent' : ''}`}>
                    {step >= 3 ? (<><Check size={15} />Sent</>) : 'Approve and send'}
                  </span>
                </div>
              </div>
              <div className={`t-empty${step >= 4 ? ' on' : ''}`}>
                <ShellEmpty icon={Inbox} title="No drafts left" line="Ahmed’s update went to his mum." />
              </div>
            </div>
          </div>
        </div>
      </ShellScreen>
    </Tablet>
  );
}

/* 5 · Next September: a new teacher opens the same record */
export function RecordScreen({ active }: { active: boolean }) {
  const step = useSequence(active, [700, 1300, 1700, 2100, 2800]);
  return (
    <Tablet label="Next September: Ustadh Yusuf opens Ahmed's record. The words to go over, the lesson history and Ustadha Amina's notes are all there.">
      <ShellScreen nav={<ShellNav who="teacher" active="Students" />}>
        <ShellHead who={{ initial: 'Y' }} title="Ahmed" icons={[Search, Ellipsis]} />
        <ShellChips items={['Record', 'Marks', 'Tasks', 'Notes']} active="Record" />
        <div className="t-row t-record-head">
          <span className="t-muted">Belongs to Ahmed · new in your class</span>
          <span className="t-teacher">
            <span className="t-muted">Teacher</span>
            <span className="swap">
              <b className={step >= 1 ? 'out' : ''}>{TEACHER}</b>
              <b className={step >= 1 ? '' : 'out'}>{NEW_TEACHER}</b>
            </span>
          </span>
        </div>
        <div className="t-split t-split-even">
          <div>
            <p className="t-sec">Words to go over</p>
            <ul className="t-marks">
              {WEEK_WORDS.map((w, i) => (
                <li key={w.id} className={step >= 2 + i || step >= 5 ? 'on' : ''}>
                  <WordCrop id={w.id} height={22} />
                  <span>{w.type}</span>
                  <small>{w.times === 1 ? 'once' : `${w.times} times`}</small>
                </li>
              ))}
            </ul>
          </div>
          <div>
            <p className="t-sec">History</p>
            <ul className="t-history">
              <li className={step >= 2 ? 'on' : ''}><b>Wednesday call</b><span>{TEACHER} · 3 marks · update sent</span></li>
              <li className={step >= 3 ? 'on' : ''}><b>Saturday, at the mosque</b><span>{TEACHER} · 3 marks</span></li>
              <li className={step >= 4 ? 'on' : ''}><b>Note</b><span>“Confident voice, keeps a steady pace.” · {TEACHER}</span></li>
            </ul>
          </div>
        </div>
        <p className={`t-banner${step >= 5 ? ' on' : ''}`}><Check size={14} />Nothing was reset when the teacher changed.</p>
      </ShellScreen>
    </Tablet>
  );
}
