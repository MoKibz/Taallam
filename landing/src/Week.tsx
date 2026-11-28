import { BookOpen, Mosque, Phone } from 'lucide-react';
import { useInView } from './bits';

type Kind = 'mosque' | 'practice' | 'call' | 'empty';
type Day = { day: string; kind: Kind; label: string };

const DAYS = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
const NOW: Day[] = DAYS.map((day, i) => (i === 0 ? { day, kind: 'mosque', label: 'Lesson at the mosque' } : { day, kind: 'empty', label: 'Nothing' }));
const WITH: Day[] = DAYS.map((day, i) =>
  i === 0 ? { day, kind: 'mosque', label: 'Lesson at the mosque' } :
  i === 4 ? { day, kind: 'call', label: 'A call with his teacher' } :
  { day, kind: 'practice', label: 'Practice at home' },
);

function Row({ title, days, note, filled }: { title: string; days: Day[]; note: string; filled?: boolean }) {
  return (
    <div className={`wk-row${filled ? ' wk-with' : ''}`}>
      <p className="wk-label">{title}</p>
      <ol className="wk-days">
        {days.map((d, i) => (
          <li key={d.day} className={`wk-cell wk-${d.kind}`} style={{ ['--i' as string]: i }}>
            <span className="wk-dot">
              {d.kind === 'mosque' ? <Mosque size={18} aria-hidden="true" /> : d.kind === 'call' ? <Phone size={18} aria-hidden="true" /> : d.kind === 'practice' ? <BookOpen size={18} aria-hidden="true" /> : null}
            </span>
            <span className="wk-day" aria-hidden="true">{d.day}</span>
            <span className="sr-only">{d.day}: {d.label}</span>
          </li>
        ))}
      </ol>
      <p className="wk-note">{note}</p>
    </div>
  );
}

/** The point of the product as a picture: one week with only the mosque day, then the same week filled in. */
export function Week() {
  const [ref, inView] = useInView<HTMLElement>({ threshold: 0.4 });
  return (
    <section ref={ref} className={`week${inView ? ' in' : ''}`} aria-labelledby="week-title">
      <h2 id="week-title">One lesson a week is a long gap.</h2>
      <div className="wk-rows">
        <Row title="Now" days={NOW} note="A lesson at the mosque, then six days until the next." />
        <Row title="With Ta’allam" days={WITH} note="The same teacher on the days between, and one record that stays with the child." filled />
      </div>
    </section>
  );
}
