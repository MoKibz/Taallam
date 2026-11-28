import { useEffect, useRef, useState } from 'react';
import type { ForwardRefExoticComponent, HTMLAttributes, RefAttributes } from 'react';
import { LazyMotion, domAnimation } from 'motion/react';
import { ArrowDown, GraduationCap, Mosque, UsersRound } from 'lucide-react';
import { DEMO_URL, pilotHref } from './config';
import { Avatar, useInView, usePrefersReducedMotion } from './bits';
import { Story, CHAPTERS } from './story/Story';
import { Week } from './Week';
import { ArrowRightIcon } from './icons/arrow-right';
import { EyeOffIcon } from './icons/eye-off';
import { MessageCircleXIcon } from './icons/message-circle-x';
import { AudioLinesIcon } from './icons/audio-lines';
import { HourglassIcon } from './icons/hourglass';
import { MessageCircleCheckIcon } from './icons/message-circle-check';
import { UserCheckIcon } from './icons/user-check';

type IconHandle = { startAnimation: () => void; stopAnimation: () => void };
type AnimatedIcon = ForwardRefExoticComponent<HTMLAttributes<HTMLDivElement> & { size?: number } & RefAttributes<IconHandle>>;

export const MESSAGE = 'A child’s Quran teacher shouldn’t stop at the mosque door.';

/** Everything the rail lists, in page order. */
const RAIL = [
  ...CHAPTERS.map((c) => ({ id: c.id, n: String(c.n), short: c.short })),
  { id: 'safety', n: '', short: 'Safety' },
  { id: 'pilot', n: '', short: 'Pilot' },
];

/* ------------------------------------------------------------------ hooks */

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

/** The id of the section crossing a line a little above the middle of the screen. */
function useActiveSection(ids: string[], deps: unknown[]) {
  const [active, setActive] = useState<string | null>(null);
  useEffect(() => {
    const els = ids.map((id) => document.getElementById(id)).filter((e): e is HTMLElement => !!e);
    const seen = new Map<string, boolean>();
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((e) => seen.set(e.target.id, e.isIntersecting));
        const hit = ids.filter((id) => seen.get(id));
        setActive(hit.length ? hit[hit.length - 1] : null);
      },
      { rootMargin: '-42% 0px -57% 0px', threshold: 0 },
    );
    els.forEach((el) => io.observe(el));
    return () => io.disconnect();
    // ids are constant; `deps` re-run the observer when the layout changes.
  }, deps);
  return active;
}

/* ------------------------------------------------------------------ buttons */

function CtaLink({ href, children, kind }: { href: string; children: React.ReactNode; kind: 'primary' | 'quiet' }) {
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
      onFocus={() => !reduced && icon.current?.startAnimation()}
      onBlur={() => icon.current?.stopAnimation()}
    >
      {children}
      <ArrowRightIcon ref={icon} size={18} className="btn-icon" aria-hidden="true" />
    </a>
  );
}

/* ------------------------------------------------------------------ rail */

function Rail({ active }: { active: string | null }) {
  const listRef = useRef<HTMLOListElement>(null);
  useEffect(() => {
    if (!active || !listRef.current) return;
    const a = listRef.current.querySelector<HTMLElement>(`[data-id="${active}"]`);
    if (!a) return;
    const list = listRef.current;
    const left = a.offsetLeft - list.clientWidth / 2 + a.clientWidth / 2;
    list.scrollTo({ left, behavior: 'smooth' });
  }, [active]);
  return (
    <nav className="rail" aria-label="Ahmed’s week, chapter by chapter">
      <ol ref={listRef}>
        {RAIL.map((r) => (
          <li key={r.id}>
            <a href={`#${r.id}`} data-id={r.id} aria-current={active === r.id ? 'step' : undefined} className={active === r.id ? 'on' : ''}>
              {r.n && <span className="rail-n">{r.n}</span>}
              <span>{r.short}</span>
            </a>
          </li>
        ))}
      </ol>
    </nav>
  );
}

/* ------------------------------------------------------------------ hero */

function Hero() {
  return (
    <section className="hero" aria-labelledby="hero-title">
      <div className="hero-text">
        <h1 id="hero-title">{MESSAGE}</h1>
        <p className="lede">
          Madrasa is an app for mosque madrasas. The same teacher can hear a child read at home on the days between, mark the
          words they find hard, and keep it all in one record that belongs to the child.
        </p>
        <div className="ctas">
          <CtaLink href={DEMO_URL} kind="primary">Try the demo</CtaLink>
          <CtaLink href={pilotHref} kind="quiet">Pilot with your madrasa</CtaLink>
        </div>
      </div>
      <div className="hero-side">
        <Week />
        <a className="follow" href="#sat">
          <Avatar kind="car" />
          <span>
            <b>Follow Ahmed through the week</b>
            <small>Ahmed is made up, like everyone on this page.</small>
          </span>
          <ArrowDown size={18} aria-hidden="true" className="follow-arrow" />
        </a>
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ who it is for */

const ROLES = [
  { Icon: GraduationCap, who: 'For teachers', line: 'Teach at the mosque or on a call, mark the exact word, and let the register and the parent update write themselves.' },
  { Icon: UsersRound, who: 'For parents', line: 'Listen to any lesson, see attendance, and read what the teacher approved, in full or in simple words.' },
  { Icon: Mosque, who: 'For madrasas', line: 'Invite your own teachers and families. When a teacher changes, every pupil’s record stays with the pupil.' },
];

function Roles() {
  return (
    <section className="section roles" aria-labelledby="roles-title">
      <p className="label">Who it is for</p>
      <h2 id="roles-title">One app, three people around one child</h2>
      <ul className="role-cards">
        {ROLES.map((r) => (
          <li key={r.who}>
            <span className="role-icon"><r.Icon size={20} aria-hidden="true" /></span>
            <h3>{r.who}</h3>
            <p>{r.line}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}

/* ------------------------------------------------------------------ safety */

const NEVER: { Icon: AnimatedIcon; worry: string; answer: string; loops?: boolean }[] = [
  { Icon: EyeOffIcon, worry: 'Your child on camera', answer: 'Only the teacher has video. The pupil’s app never asks for the camera.' },
  { Icon: MessageCircleXIcon, worry: 'A private chat with your child', answer: 'There is no chat at all, and no screen sharing.' },
  { Icon: AudioLinesIcon, worry: 'A lesson you can’t hear', answer: 'You can listen to any lesson, silently, without asking first.', loops: true },
  { Icon: HourglassIcon, worry: 'Recordings kept for good', answer: 'Every recording is deleted 48 hours after the lesson.' },
  { Icon: MessageCircleCheckIcon, worry: 'Messages sent without the teacher', answer: 'A teacher reads and approves every message before it reaches you.' },
  { Icon: UserCheckIcon, worry: 'Progress lost with a new teacher', answer: 'The record belongs to your child and moves with them.' },
];

function Never({ p, delay }: { p: (typeof NEVER)[number]; delay: number }) {
  const icon = useRef<IconHandle>(null);
  const reduced = usePrefersReducedMotion();
  const [ref, inView] = useInView<HTMLLIElement>({ threshold: 0.6 });
  useEffect(() => {
    if (!inView || reduced) return;
    const a = window.setTimeout(() => icon.current?.startAnimation(), delay + 350);
    const b = p.loops ? window.setTimeout(() => icon.current?.stopAnimation(), delay + 2200) : 0;
    return () => {
      window.clearTimeout(a);
      window.clearTimeout(b);
    };
  }, [inView, reduced, delay, p.loops]);
  return (
    <li ref={ref} className={`never${inView ? ' in' : ''}`} style={{ ['--d' as string]: `${delay}ms` }}>
      <p.Icon ref={icon} size={22} className="never-icon" aria-hidden="true" />
      <div>
        <h3>
          <span className="sr-only">Never: </span>
          <s className="never-worry">{p.worry}</s>
        </h3>
        <p>{p.answer}</p>
      </div>
    </li>
  );
}

function Safety() {
  return (
    <section className="section safety" id="safety" aria-labelledby="safety-title">
      <p className="label">Safety</p>
      <h2 id="safety-title">What never happens</h2>
      <p className="section-lede">The things parents ask about first, ruled out by how the app is built.</p>
      <ul className="nevers">
        {NEVER.map((p, i) => (
          <Never key={p.worry} p={p} delay={(i % 2) * 90} />
        ))}
      </ul>
      <p className="footnote">
        An honest note: this is a hackathon prototype. Lesson recording, and its 48-hour deletion, are designed but not built yet.
      </p>
    </section>
  );
}

/* ------------------------------------------------------------------ pilot */

function Pilot() {
  return (
    <section className="section pilot" id="pilot" aria-labelledby="pilot-title">
      <p className="closing">{MESSAGE}</p>
      <p className="label">Pilot</p>
      <h2 id="pilot-title">Try it with ten pupils for four weeks</h2>
      <p className="pilot-plan">
        <span><b>One</b> madrasa,</span> <span><b>two</b> teachers,</span> <span><b>ten</b> pupils,</span> <span><b>four</b> weeks.</span>
      </p>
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
          <p>Made-up names are used throughout. Ahmed, Maryam, Zayd, Ustadha Amina and Ustadh Yusuf are not real people.</p>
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
  const reduced = usePrefersReducedMotion();
  const wide = useMediaQuery('(min-width: 1000px)');
  const sticky = wide && !reduced;
  const active = useActiveSection(RAIL.map((r) => r.id), [sticky]);

  // Review aid: ?chapter=1..7 (or a #hash) scrolls straight to that part of the story.
  useEffect(() => {
    const q = new URLSearchParams(location.search).get('chapter');
    const id = q ? RAIL[Number(q) - 1]?.id : location.hash.slice(1);
    if (!id) return;
    const t = window.setTimeout(() => document.getElementById(id)?.scrollIntoView({ block: 'start', behavior: 'instant' }), 60);
    return () => window.clearTimeout(t);
  }, []);

  return (
    <LazyMotion features={domAnimation} strict>
      <a className="skip" href="#content">Skip to content</a>
      <div className="page">
        <header className="top">
          <div className="top-capsule">
            <a className="wordmark" href="#content" aria-label="Madrasa, back to top">Madrasa</a>
            <Rail active={active} />
            <a className="top-link" href={pilotHref}>Pilot with your madrasa</a>
          </div>
        </header>
        <main id="content" tabIndex={-1}>
          <Hero />
          <h2 className="sr-only">Ahmed’s week</h2>
          <Story sticky={sticky} activeId={active} />
          <Roles />
          <Safety />
          <Pilot />
        </main>
        <Footer />
      </div>
    </LazyMotion>
  );
}
