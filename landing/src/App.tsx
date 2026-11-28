import { useEffect, useRef, useState } from 'react';
import { LazyMotion, domAnimation } from 'motion/react';
import { DEMO_URL, pilotHref } from './config';
import { usePrefersReducedMotion } from './bits';
import { Ascii, SCENES } from './Ascii';
import type { Scene } from './Ascii';
import { Story } from './story/Story';
import { IPhone } from './story/shots';
import { Week } from './Week';
import { ArrowRightIcon } from './icons/arrow-right';

type IconHandle = { startAnimation: () => void; stopAnimation: () => void };

const ACCENTS = ['red', 'blue'] as const;
type Accent = (typeof ACCENTS)[number];

function useMediaQuery(q: string) {
  const [on, setOn] = useState(() => typeof window !== 'undefined' && window.matchMedia(q).matches);
  useEffect(() => {
    const mq = window.matchMedia(q);
    const f = () => setOn(mq.matches);
    f();
    mq.addEventListener('change', f);
    return () => mq.removeEventListener('change', f);
  }, [q]);
  return on;
}

function Cta({ href, children, kind }: { href: string; children: React.ReactNode; kind: 'primary' | 'quiet' }) {
  const icon = useRef<IconHandle>(null);
  const reduced = usePrefersReducedMotion();
  const external = /^https?:/.test(href);
  return (
    <a
      className={`btn btn-${kind}`}
      href={href}
      {...(external ? { target: '_blank', rel: 'noopener' } : {})}
      onMouseEnter={() => !reduced && icon.current?.startAnimation()}
      onMouseLeave={() => icon.current?.stopAnimation()}
    >
      {children}
      <ArrowRightIcon ref={icon} size={18} className="btn-icon" aria-hidden="true" />
    </a>
  );
}

function Nav() {
  return (
    <header className="top">
      <div className="top-bar">
        <a className="wordmark" href="#content" aria-label="Madrasa, back to top">Madrasa</a>
        <nav className="top-links" aria-label="Sections">
          <a href="#demo">How it works</a>
          <a href="#safety">Safety</a>
          <a href="#pilot">Pilot</a>
        </nav>
        <div className="top-actions">
          <a className="top-btn top-btn-quiet" href={DEMO_URL}>Try the demo</a>
          <a className="top-btn" href={pilotHref}>Pilot with your madrasa</a>
        </div>
      </div>
    </header>
  );
}

function Hero({ scene }: { scene: Scene }) {
  return (
    <section className="hero band" aria-labelledby="hero-title">
      <Ascii scene={scene} />
      <div className="hero-copy">
        <p className="pill">Built at the Mosque &amp; Madrassah Hackathon 2026</p>
        <h1 id="hero-title">A child’s Quran teacher shouldn’t stop at the mosque door.</h1>
        <p className="lede">The same teacher hears your child read at home on the days between, and marks the words they find hard.</p>
        <div className="ctas">
          <Cta href={DEMO_URL} kind="primary">Try the demo</Cta>
          <Cta href={pilotHref} kind="quiet">Pilot with your madrasa</Cta>
        </div>
      </div>
      <div className="hero-phones" aria-hidden="true">
        <IPhone shot="mosque" decorative />
        <IPhone shot="home" decorative />
      </div>
    </section>
  );
}

const SAFETY = [
  ['No camera on your child', 'Only the teacher has video. The pupil’s app never asks for the camera.'],
  ['No private chat', 'There is no chat between a teacher and a child, and no screen sharing.'],
  ['No lesson you can’t hear', 'A parent can listen to any lesson, silently, without asking first.'],
  ['No recording kept', 'Recordings are deleted 48 hours after the lesson.'],
  ['No message without the teacher', 'A teacher reads and approves every update before it reaches you.'],
  ['No progress lost', 'The record belongs to the child and moves with them to a new teacher.'],
] as const;

function Safety() {
  return (
    <section className="section" id="safety" aria-labelledby="safety-title">
      <h2 id="safety-title">What never happens</h2>
      <dl className="rules">
        {SAFETY.map(([rule, why]) => (
          <div key={rule}>
            <dt>{rule}</dt>
            <dd>{why}</dd>
          </div>
        ))}
      </dl>
      <p className="footnote">This is a hackathon prototype. Lesson recording, and its 48-hour deletion, are designed but not built yet.</p>
    </section>
  );
}

function Pilot({ scene }: { scene: Scene }) {
  return (
    <section className="pilot band" id="pilot" aria-labelledby="pilot-title">
      <Ascii scene={scene} />
      <div className="pilot-copy">
        <h2 id="pilot-title">Try it with ten pupils for four weeks.</h2>
        <p className="lede">One madrasa, two teachers, ten pupils. We would count the lessons held on days without mosque, the time teachers spend on admin, and the updates parents read.</p>
        <div className="ctas">
          <Cta href={pilotHref} kind="primary">Pilot with your madrasa</Cta>
          <Cta href={DEMO_URL} kind="quiet">Try the demo</Cta>
        </div>
      </div>
    </section>
  );
}

function Footer() {
  return (
    <footer className="footer">
      <div className="footer-inner">
        <div>
          <p className="wordmark">Madrasa</p>
          <p>Working name. Built at the Mosque &amp; Madrassah Hackathon 2026, London.</p>
          <p>Ahmed, his mum and Ustadha Amina are made up.</p>
        </div>
        <div className="credits">
          <p className="credits-title">Sources and licences</p>
          <p>
            The Quran page in the screenshots is the printed artwork of the King Fahd Glorious Qur’an Printing Complex (Madani
            mushaf, Hafs), used under its <a href="https://qurancomplex.gov.sa/mushaf-printing">usage permission</a> and shown unaltered.
          </p>
          <p>
            Word positions in the app: “quran-svg-elements” by Quran.ws,{' '}
            <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>,{' '}
            <a href="https://github.com/quran-ws/quran-svg-elements">github.com/quran-ws/quran-svg-elements</a>.
          </p>
          <p>
            Icons from <a href="https://lucide.dev">Lucide</a> (ISC) and <a href="https://lucide-animated.com">lucide-animated</a> (MIT).
            Typeface Inter (SIL Open Font Licence).
          </p>
        </div>
      </div>
    </footer>
  );
}

/** Review only: compare the background scenes and the accent colour. Remove once one is chosen. */
function Switcher({ scene, accent, set }: { scene: Scene; accent: Accent; set: (s: Scene, a: Accent) => void }) {
  return (
    <aside className="switcher" aria-label="Prototype options">
      <div role="group" aria-label="Background">
        {SCENES.map((s) => (
          <button key={s} type="button" aria-pressed={s === scene} onClick={() => set(s, accent)}>{s}</button>
        ))}
      </div>
      <div role="group" aria-label="Accent colour">
        {ACCENTS.map((a) => (
          <button key={a} type="button" aria-pressed={a === accent} onClick={() => set(scene, a)}>{a}</button>
        ))}
      </div>
    </aside>
  );
}

export function App() {
  const reduced = usePrefersReducedMotion();
  const wide = useMediaQuery('(min-width: 1000px)');
  const [{ scene, accent }, setLook] = useState(() => {
    const q = new URLSearchParams(location.search);
    const s = q.get('bg') as Scene, a = q.get('accent') as Accent;
    const look = { scene: SCENES.includes(s) ? s : 'stars', accent: ACCENTS.includes(a) ? a : 'red' } as { scene: Scene; accent: Accent };
    document.documentElement.dataset.accent = look.accent; // before first paint, so nothing fades from the old colour
    return look;
  });
  const set = (s: Scene, a: Accent) => {
    setLook({ scene: s, accent: a });
    const q = new URLSearchParams(location.search);
    q.delete('hero');
    q.set('bg', s);
    q.set('accent', a);
    history.replaceState(null, '', `?${q}${location.hash}`);
  };
  useEffect(() => {
    document.documentElement.dataset.accent = accent;
  }, [accent]);

  // A link to a section (#safety) should land there even though the page renders after load.
  useEffect(() => {
    const id = location.hash.slice(1);
    if (id) requestAnimationFrame(() => document.getElementById(id)?.scrollIntoView({ block: 'start', behavior: 'instant' }));
  }, []);

  return (
    <LazyMotion features={domAnimation} strict>
      <a className="skip" href="#content">Skip to content</a>
      <Nav />
      <main id="content" tabIndex={-1}>
        <Hero scene={scene} />
        <Week />
        <Story pinned={wide && !reduced} />
        <Safety />
        <Pilot scene={scene} />
      </main>
      <Footer />
      <Switcher scene={scene} accent={accent} set={set} />
    </LazyMotion>
  );
}
