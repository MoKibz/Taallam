import { BookOpen, Mosque, Phone } from 'lucide-react';
import { useInView } from './bits';

type Kind = 'mosque' | 'practice' | 'call' | 'empty';
type Day = { day: string; kind: Kind; href?: string; label: string };

const DAYS = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

const BEFORE: Day[] = DAYS.map((day, i) =>
  i === 0 ? { day, kind: 'mosque', label: 'Lesson at the mosque' } : { day, kind: 'empty', label: 'Nothing' },
);

const AFTER: Day[] = [
  { day: 'Sat', kind: 'mosque', href: '#sat', label: 'Lesson at the mosque' },
  { day: 'Sun', kind: 'practice', href: '#home', label: 'Practice at home' },
  { day: 'Mon', kind: 'practice', href: '#home', label: 'Practice at home' },
  { day: 'Tue', kind: 'practice', href: '#home', label: 'Practice at home' },
  { day: 'Wed', kind: 'call', href: '#call', label: 'A call with his teacher' },
  { day: 'Thu', kind: 'practice', href: '#home', label: 'Practice at home' },
  { day: 'Fri', kind: 'practice', href: '#home', label: 'Practice at home' },
];

function Cell({ d, i }: { d: Day; i: number }) {
  const icon =
    d.kind === 'mosque' ? <Mosque size={18} aria-hidden="true" /> :
    d.kind === 'call' ? <Phone size={18} aria-hidden="true" /> :
    d.kind === 'practice' ? <BookOpen size={18} aria-hidden="true" /> : null;
  const inner = (
    <>
      <span className="wk-dot">{icon}</span>
      <span className="wk-day" aria-hidden="true">{d.day}</span>
      <span className="sr-only">{d.day}: {d.label}</span>
    </>
  );
  const cls = `wk-cell wk-${d.kind}`;
  const style = { ['--i' as string]: i };
  return (
    <li className={cls} style={style}>
      {d.href ? <a href={d.href} title={d.label}>{inner}</a> : <span title={d.label}>{inner}</span>}
    </li>
  );
}

/** The message as a picture: one week with only the mosque day, then the same week filled in. */
export function Week() {
  const [ref, inView] = useInView<HTMLDivElement>({ threshold: 0.4 });
  return (
    <div ref={ref} className={`week${inView ? ' in' : ''}`}>
      <p className="wk-title">Ahmed’s week</p>
      <div className="wk-row">
        <p className="wk-label">Now</p>
        <ol className="wk-days">{BEFORE.map((d, i) => <Cell key={d.day} d={d} i={i} />)}</ol>
        <p className="wk-note">One lesson at the mosque, then six days until the next.</p>
      </div>
      <div className="wk-row wk-with">
        <p className="wk-label">With Madrasa</p>
        <ol className="wk-days">{AFTER.map((d, i) => <Cell key={d.day} d={d} i={i} />)}</ol>
        <p className="wk-note">
          The same teacher on the days between, and <a href="#next-year">one record</a> that stays with him.
        </p>
      </div>
      <ul className="wk-key" aria-hidden="true">
        <li><Mosque size={14} /> Mosque</li>
        <li><BookOpen size={14} /> Practice</li>
        <li><Phone size={14} /> Call</li>
      </ul>
    </div>
  );
}
