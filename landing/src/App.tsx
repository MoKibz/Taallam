import { useEffect, useRef, useState } from 'react';
import type { ForwardRefExoticComponent, HTMLAttributes, RefAttributes } from 'react';
import { LazyMotion, domAnimation, m, useScroll, useTransform } from 'motion/react';
import type { MotionStyle, MotionValue } from 'motion/react';
import { BookOpen, Check, Headphones, Volume2 } from 'lucide-react';
import { DEMO_URL, pilotHref } from './config';
import { LiveDemo } from './LiveDemo';
import { WordCrop } from './quran';
import { Avatar, Reveal, TEACHER, useInView, usePrefersReducedMotion } from './bits';
import { ArrowRightIcon } from './icons/arrow-right';
import { EyeOffIcon } from './icons/eye-off';
import { MessageCircleXIcon } from './icons/message-circle-x';
import { AudioLinesIcon } from './icons/audio-lines';
import { HourglassIcon } from './icons/hourglass';
import { MessageCircleCheckIcon } from './icons/message-circle-check';
import { UserCheckIcon } from './icons/user-check';

type IconHandle = { startAnimation: () => void; stopAnimation: () => void };
type AnimatedIcon = ForwardRefExoticComponent<HTMLAttributes<HTMLDivElement> & { size?: number } & RefAttributes<IconHandle>>;

/* ------------------------------------------------------------------ buttons */

function CtaLink({ href, children, kind }: { href: string; children: React.ReactNode; kind: 'primary' | 'quiet' }) {
  const icon = useRef<IconHandle>(null);
  const reduced = usePrefersReducedMotion();
  const external = /^(https?:|mailto:)/.test(href);
  return (
    <a
      className={`btn btn-${kind}`}
      href={href}
      {...(external && href.startsWith('http') ? { target: '_blank', rel: 'noopener' } : {})}
      onMouseEnter={() => !reduced && icon.current?.startAnimation()}
      onMouseLeave={() => icon.current?.stopAnimation()}
      onFocus={() => !reduced && icon.current?.startAnimation()}
      onBlur={() => icon.current?.stopAnimation()}
    >
      {children}
      <ArrowRightIcon ref={icon} size={18} className="btn-icon" aria-hidden="true" />
    </a>
  );
}

function SectionLabel({ children }: { children: React.ReactNode }) {
  return <p className="label">{children}</p>;
}

/* ------------------------------------------------------------------ hero */

function Hero() {
  return (
    <section className="hero" aria-labelledby="hero-title">
      <div className="hero-text">
        <h1 id="hero-title">
          Quran lessons at home, <span className="soft">on the same page as the teacher.</span>
        </h1>
        <p className="lede">
          Madrasa is an app for mosque madrasas. The teacher calls, both open the same mushaf page, and every word the teacher
          marks appears on the child’s screen and is kept in the child’s own record.
        </p>
        <div className="ctas">
          <CtaLink href={DEMO_URL} kind="primary">Try the demo</CtaLink>
          <CtaLink href={pilotHref} kind="quiet">Pilot with your madrasa</CtaLink>
        </div>
      </div>
      <div className="hero-demo" id="demo">
        <LiveDemo />
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ problem */

const PROBLEMS = [
  'A typical child is at the mosque about two days a week. On the other days nobody hears them read, and they forget.',
  'Teachers spend their evenings on registers, notes and messages home.',
  'When a teacher changes, the progress stays in the old teacher’s notebook, and the child starts again.',
];

function ProblemLine({ text, i, progress, reduced }: { text: string; i: number; progress: MotionValue<number>; reduced: boolean }) {
  const n = PROBLEMS.length;
  const opacity = useTransform(progress, [i / n, (i + 0.8) / n], [0.28, 1]);
  return (
    <m.p className="problem-line" style={reduced ? undefined : { opacity }}>
      {text}
    </m.p>
  );
}

function Problem() {
  const ref = useRef<HTMLDivElement>(null);
  const reduced = usePrefersReducedMotion();
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start 0.8', 'end 0.55'] });
  return (
    <section className="section problem" aria-labelledby="problem-title">
      <div className="side">
        <SectionLabel>The problem</SectionLabel>
        <h2 id="problem-title" className="sr-only">The problem</h2>
      </div>
      <div className="main" ref={ref}>
        {PROBLEMS.map((t, i) => (
          <ProblemLine key={i} text={t} i={i} progress={scrollYProgress} reduced={reduced} />
        ))}
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ week */

const DAYS = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const EVENTS: Record<number, { title: string; text: string; place: string }> = {
  0: { title: 'At the mosque', place: 'In person', text: 'Ahmed reads to Ustadha Amina. She marks two words in the app as he goes.' },
  4: { title: 'A short call at home', place: 'On the app', text: 'Same teacher, same page. Saturday’s marks are already there.' },
  5: { title: 'Practice', place: 'On his own', text: 'Ahmed goes over the words he found hard, and only those.' },
  7: { title: 'Back at the mosque', place: 'In person', text: 'One record. The next task is already set.' },
};

function Week() {
  const ref = useRef<HTMLOListElement>(null);
  const reduced = usePrefersReducedMotion();
  const [inRef, inView] = useInView<HTMLDivElement>();
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start 0.85', 'end 0.45'] });
  const fill = useTransform(scrollYProgress, [0, 1], [0, 1]);
  return (
    <section className="section week" aria-labelledby="week-title" id="how">
      <div className="side">
        <SectionLabel>How it works</SectionLabel>
      </div>
      <div className="main" ref={inRef}>
        <h2 id="week-title">A week with Madrasa</h2>
        <p className="section-lede">Mosque days and app days, one teacher, one record.</p>
        <div className={`timeline${inView ? ' in' : ''}`}>
          <div className="track" aria-hidden="true">
            <m.span className="track-fill" style={{ '--p': reduced ? 1 : fill } as MotionStyle} />
          </div>
          <ol ref={ref}>
            {DAYS.map((d, i) => {
              const e = EVENTS[i];
              return (
                <li key={i} className={e ? 'day has' : 'day'} style={{ transitionDelay: `${i * 70}ms` }}>
                  <span className="day-name">{i === 7 ? 'Next Sat' : d}</span>
                  <span className="dot" aria-hidden="true" />
                  {e && (
                    <div className="event">
                      <span className="place">{e.place}</span>
                      <h3>{e.title}</h3>
                      <p>{e.text}</p>
                    </div>
                  )}
                </li>
              );
            })}
          </ol>
        </div>
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ roles */

function PupilMock() {
  return (
    <div className="mock" aria-label="Example pupil screen" role="group">
      <p className="mock-hello">Hello, Ahmed</p>
      <div className="mock-card">
        <span className="mock-small">Today</span>
        <b className="mock-title">At-Tariq · ayah 1–17</b>
        <span className="mock-small">Reading · due today</span>
        <span className="mock-read" aria-hidden="true"><BookOpen size={18} />Read</span>
      </div>
      <p className="mock-sec">Words to go over</p>
      <div className="mock-words">
        <span className="mock-word"><WordCrop id="86:4:3" height={30} /><small>3 times</small></span>
        <span className="mock-word"><WordCrop id="86:9:2" height={30} /><small>2 times</small></span>
      </div>
    </div>
  );
}

const UPDATE = {
  standard:
    'Ahmed read At-Tariq, ayahs 1–10, today. Three words to go over, all tajweed (holding the long vowels). Next lesson: ayahs 1–17. Please listen to him read once before Wednesday.',
  simple: 'Ahmed read well today. He has 3 words to practise. Please listen to him read once before Wednesday.',
};

function ParentMock() {
  const [simple, setSimple] = useState(false);
  return (
    <div className="mock" aria-label="Example parent screen" role="group">
      <div className="mock-live">
        <div>
          <b>Ahmed’s lesson is live</b>
          <span>with {TEACHER}</span>
        </div>
        <span className="mock-listen" aria-hidden="true"><Headphones size={16} />Listen</span>
      </div>
      <p className="mock-note">Your microphone and camera stay off.</p>
      <div className="mock-card">
        <div className="mock-row">
          <span className="mock-small">From {TEACHER}</span>
          <span className="mock-approved"><Check size={12} aria-hidden="true" />Approved by teacher</span>
        </div>
        <div className="seg" role="group" aria-label="Wording">
          <button type="button" aria-pressed={!simple} onClick={() => setSimple(false)}>Standard</button>
          <button type="button" aria-pressed={simple} onClick={() => setSimple(true)}>Simple</button>
        </div>
        <p className={`mock-update${simple ? ' simple' : ''}`} aria-live="polite">{simple ? UPDATE.simple : UPDATE.standard}</p>
        <span className="mock-aloud" aria-hidden="true"><Volume2 size={14} />Read aloud</span>
      </div>
    </div>
  );
}

function TeacherMock() {
  return (
    <div className="mock" aria-label="Example teacher screen" role="group">
      <div className="mock-row">
        <b className="mock-title">Register</b>
        <span className="mock-small">Wednesday</span>
      </div>
      <ul className="mock-register">
        <li><Avatar kind="car" size="s" /><span>Ahmed</span><em className="st present">Present</em><small>from the call</small></li>
        <li><Avatar kind="kite" size="s" /><span>Maryam</span><em className="st present">Present</em><small>from the call</small></li>
        <li><Avatar kind="rocket" size="s" /><span>Zayd</span><em className="st late">Late</em><small>changed by you</small></li>
      </ul>
      <p className="mock-sec">Needs help</p>
      <div className="mock-help">
        <Avatar kind="car" size="s" />
        <div>
          <b>Ahmed</b>
          <span>Same word marked 3 times</span>
        </div>
        <WordCrop id="86:4:3" height={26} />
      </div>
    </div>
  );
}

const ROLES = [
  {
    id: 'pupil',
    who: 'For the pupil',
    title: 'A page and a Read button.',
    text: 'The child answers the call and reads. They hear and see their teacher; nobody sees them.',
    points: ['Today’s task, set by the teacher', 'The exact words their teacher marked', 'Practice made from their own mistakes'],
    mock: <PupilMock />,
  },
  {
    id: 'parent',
    who: 'For the parent',
    title: 'Listen in, any time.',
    text: 'Parents can join any lesson silently, and get a short update after it, in standard or simple wording.',
    points: ['No microphone, no camera', 'Every mark and note is visible to you', 'Nothing arrives until the teacher approves it'],
    mock: <ParentMock />,
  },
  {
    id: 'teacher',
    who: 'For the teacher',
    title: 'Teach. The paperwork follows.',
    text: 'The lesson itself fills in the register, the progress notes and the draft message home.',
    points: ['Tap a word to mark it', 'A register that fills itself', 'See who needs help, and why'],
    mock: <TeacherMock />,
  },
];

function Roles() {
  return (
    <section className="section roles" aria-labelledby="roles-title" id="roles">
      <div className="side">
        <SectionLabel>Who it is for</SectionLabel>
      </div>
      <div className="main">
        <h2 id="roles-title">Three people, one lesson</h2>
        <div className="role-list">
          {ROLES.map((r, i) => (
            <Reveal key={r.id} className={`role${i % 2 ? ' flip' : ''}`}>
              <div className="role-text">
                <p className="role-who">{r.who}</p>
                <h3>{r.title}</h3>
                <p>{r.text}</p>
                <ul className="ruled">
                  {r.points.map((p) => (
                    <li key={p}>{p}</li>
                  ))}
                </ul>
              </div>
              <div className="role-mock">{r.mock}</div>
            </Reveal>
          ))}
        </div>
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ trust */

const PROMISES: { Icon: AnimatedIcon; title: string; text: string; loops?: boolean }[] = [
  { Icon: EyeOffIcon, title: 'The child is never on camera.', text: 'Only the teacher has video. The pupil’s app never asks for the camera.' },
  { Icon: MessageCircleXIcon, title: 'No private chat with a child.', text: 'There is no chat at all, and no screen sharing.' },
  { Icon: AudioLinesIcon, title: 'A parent can listen to any lesson.', text: 'Silently, without asking first. The teacher sees that a parent is there.', loops: true },
  { Icon: HourglassIcon, title: 'Recordings are deleted after 48 hours.', text: 'Every recording has an expiry time set when it is made.' },
  { Icon: MessageCircleCheckIcon, title: 'A teacher approves every message.', text: 'Nothing is sent to a parent automatically.' },
  { Icon: UserCheckIcon, title: 'The record belongs to the child.', text: 'Marks, tasks and notes stay with the pupil when the teacher or madrasa changes.' },
];

function Promise_({ p, delay }: { p: (typeof PROMISES)[number]; delay: number }) {
  const icon = useRef<IconHandle>(null);
  const reduced = usePrefersReducedMotion();
  const [ref, inView] = useInView<HTMLLIElement>();
  useEffect(() => {
    if (!inView || reduced) return;
    const a = window.setTimeout(() => icon.current?.startAnimation(), delay + 200);
    const b = p.loops ? window.setTimeout(() => icon.current?.stopAnimation(), delay + 2200) : 0;
    return () => {
      window.clearTimeout(a);
      window.clearTimeout(b);
    };
  }, [inView, reduced, delay, p.loops]);
  return (
    <li
      ref={ref}
      className={`promise reveal${inView ? ' in' : ''}`}
      style={{ transitionDelay: `${delay}ms` }}
      onMouseEnter={() => !reduced && icon.current?.startAnimation()}
      onMouseLeave={() => icon.current?.stopAnimation()}
    >
      <p.Icon ref={icon} size={22} className="promise-icon" aria-hidden="true" />
      <div>
        <h3>{p.title}</h3>
        <p>{p.text}</p>
      </div>
    </li>
  );
}

function Trust() {
  return (
    <section className="section trust" aria-labelledby="trust-title" id="trust">
      <div className="side">
        <SectionLabel>Safety</SectionLabel>
      </div>
      <div className="main">
        <h2 id="trust-title">Six promises, built into the app</h2>
        <p className="section-lede">Most of the people using Madrasa are children. These rules are part of the product, not settings.</p>
        <ul className="promises">
          {PROMISES.map((p, i) => (
            <Promise_ key={p.title} p={p} delay={(i % 2) * 80 + Math.floor(i / 2) * 60} />
          ))}
        </ul>
        <p className="footnote">
          An honest note: this is a hackathon prototype. Lesson recording, and its 48-hour deletion, are designed but not built yet.
        </p>
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ pilot */

function Pilot() {
  return (
    <section className="section pilot" aria-labelledby="pilot-title" id="pilot">
      <div className="side">
        <SectionLabel>Pilot</SectionLabel>
      </div>
      <div className="main">
        <h2 id="pilot-title">Try it with your madrasa</h2>
        <Reveal>
          <p className="pilot-plan">
            <span><b>One</b> madrasa,</span> <span><b>two</b> teachers,</span> <span><b>ten</b> pupils,</span> <span><b>four</b> weeks.</span>
          </p>
        </Reveal>
        <div className="pilot-cols">
          <div>
            <h3>What we would measure</h3>
            <ul className="ruled">
              <li>Lessons held on days without mosque</li>
              <li>Teacher minutes spent on admin</li>
              <li>Parent updates read</li>
            </ul>
          </div>
          <div>
            <h3>How it runs</h3>
            <ul className="ruled">
              <li>On the free plan</li>
              <li>The madrasa adds its own teachers and pupils</li>
              <li>The madrasa controls every account</li>
            </ul>
          </div>
        </div>
        <div className="ctas">
          <CtaLink href={pilotHref} kind="primary">Pilot with your madrasa</CtaLink>
          <CtaLink href={DEMO_URL} kind="quiet">Try the demo</CtaLink>
        </div>
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ footer */

function Footer() {
  return (
    <footer className="footer">
      <div className="footer-inner">
        <div>
          <p className="wordmark">Madrasa</p>
          <p>Working name. Built at the Mosque &amp; Madrassah Hackathon 2026, London.</p>
          <p>Made-up names are used throughout. Ahmed, Maryam, Zayd and Ustadha Amina are not real people.</p>
        </div>
        <div className="credits">
          <p className="credits-title">Sources and licences</p>
          <p>
            Quran page 591: printed artwork of the King Fahd Glorious Qur’an Printing Complex (Madani mushaf, Hafs), used
            under its <a href="https://qurancomplex.gov.sa/mushaf-printing">usage permission</a>. Shown as an unaltered image.
          </p>
          <p>
            Word positions: data from “quran-svg-elements” by Quran.ws, licensed{' '}
            <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>. Source:{' '}
            <a href="https://github.com/quran-ws/quran-svg-elements">github.com/quran-ws/quran-svg-elements</a>. Version: build
            2026-11-22, pipeline 631cdcf. Modified: yes (word text removed; boxes unchanged).
          </p>
          <p>
            Animated icons from <a href="https://lucide-animated.com">lucide-animated</a> (MIT) and icons from{' '}
            <a href="https://lucide.dev">Lucide</a> (ISC). Typeface Inter (SIL Open Font Licence).
          </p>
        </div>
      </div>
    </footer>
  );
}

/* ------------------------------------------------------------------ page */

export function App() {
  return (
    <LazyMotion features={domAnimation} strict>
      <a className="skip" href="#content">Skip to content</a>
      <header className="top">
        <a className="wordmark" href="#content" aria-label="Madrasa, back to top">Madrasa</a>
        <nav aria-label="Sections">
          <a href="#how">How it works</a>
          <a href="#roles">Who it is for</a>
          <a href="#trust">Safety</a>
          <a href="#pilot">Pilot</a>
        </nav>
      </header>
      <main id="content" tabIndex={-1}>
        <Hero />
        <Problem />
        <Week />
        <Roles />
        <Trust />
        <Pilot />
      </main>
      <Footer />
    </LazyMotion>
  );
}
