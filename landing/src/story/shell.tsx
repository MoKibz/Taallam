import type { ReactNode } from 'react';
import type { LucideIcon } from 'lucide-react';
import { Bell, Ellipsis, House, MessageSquare, Search, Sun, Users } from 'lucide-react';
import { Avatar } from '../bits';

// The app shell drawn in the mock screens: a large-title header with a capsule of
// icons, pill chips for views, a floating capsule for navigation, action tiles and
// empty states. Lesson and reader screens use none of this beyond a slim top line.

type Who = { kind: 'car' | 'kite' | 'rocket' } | { initial: string };

export function ShellHead({ who, title, icons = [Search, Bell] }: { who: Who; title: string; icons?: LucideIcon[] }) {
  return (
    <div className="sh-head">
      {'kind' in who ? <Avatar kind={who.kind} size="s" /> : <span className="sh-initial">{who.initial}</span>}
      <b className="sh-title">{title}</b>
      <span className="sh-capsule">
        {icons.map((I, i) => (
          <span key={i} className="sh-cap-btn"><I size={15} /></span>
        ))}
      </span>
    </div>
  );
}

export function ShellChips({ items, active }: { items: string[]; active: string }) {
  return (
    <div className="sh-chips">
      {items.map((t) => (
        <span key={t} className={`sh-chip${t === active ? ' on' : ''}`}>{t}</span>
      ))}
    </div>
  );
}

const TEACHER_NAV: [string, LucideIcon][] = [['Today', Sun], ['Students', Users], ['Updates', MessageSquare], ['More', Ellipsis]];
const FAMILY_NAV: [string, LucideIcon][] = [['Home', House], ['More', Ellipsis]];

export function ShellNav({ who, active }: { who: 'teacher' | 'family'; active: string }) {
  const items = who === 'teacher' ? TEACHER_NAV : FAMILY_NAV;
  return (
    <div className={`sh-nav sh-nav-${who}`}>
      {items.map(([label, I]) => (
        <span key={label} className={`sh-nav-item${label === active ? ' on' : ''}`}>
          <I size={17} />
          <small>{label}</small>
        </span>
      ))}
    </div>
  );
}

export function ShellTiles({ items, pressed }: { items: [string, LucideIcon][]; pressed?: string }) {
  return (
    <div className="sh-tiles">
      {items.map(([label, I]) => (
        <span key={label} className={`sh-tile${label === pressed ? ' pressed' : ''}`}>
          <span className="sh-tile-box"><I size={20} /></span>
          <small>{label}</small>
        </span>
      ))}
    </div>
  );
}

export function ShellEmpty({ icon: I, title, line }: { icon: LucideIcon; title: string; line: string }) {
  return (
    <div className="sh-empty">
      <span className="sh-empty-icon"><I size={18} /></span>
      <b>{title}</b>
      <span>{line}</span>
    </div>
  );
}

/** A screen with the shell: content scrolls under a floating nav. */
export function ShellScreen({ children, nav }: { children: ReactNode; nav?: ReactNode }) {
  return (
    <div className={`sh-screen${nav ? ' has-nav' : ''}`}>
      {children}
      {nav}
    </div>
  );
}
