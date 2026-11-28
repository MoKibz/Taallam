import { useEffect, useRef, useState } from 'react';
import type { ReactNode, RefObject } from 'react';
import { Car, Rocket } from 'lucide-react';

// Made-up people only. Pupils are shown with an object, never a photo.
export const PUPILS = {
  ahmed: { name: 'Ahmed', avatar: 'car' },
  maryam: { name: 'Maryam', avatar: 'kite' },
  zayd: { name: 'Zayd', avatar: 'rocket' },
} as const;
export const TEACHER = 'Ustadha Amina';

/** A kite drawn for this page (Lucide has no kite), in the same 24px stroke style. */
function Kite({ size }: { size: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M13 2 20 9l-7 9-7-9z" />
      <path d="M13 2v16M6 9h14" />
      <path d="M13 18c-1 2-3 2-4 1s-3-1-4 1" />
    </svg>
  );
}

export function Avatar({ kind, size = 'm' }: { kind: 'car' | 'kite' | 'rocket'; size?: 's' | 'm' }) {
  const px = size === 's' ? 14 : 18;
  return (
    <span className={`avatar avatar-${kind} avatar-${size}`} aria-hidden="true">
      {kind === 'car' ? <Car size={px} /> : kind === 'rocket' ? <Rocket size={px} /> : <Kite size={px} />}
    </span>
  );
}

export function usePrefersReducedMotion() {
  const [reduced, setReduced] = useState(
    () => typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches,
  );
  useEffect(() => {
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    const on = () => setReduced(mq.matches);
    mq.addEventListener('change', on);
    return () => mq.removeEventListener('change', on);
  }, []);
  return reduced;
}

/** True once (or while, if `once` is false) the element is on screen. */
export function useInView<T extends Element>(opts: { once?: boolean; margin?: string; threshold?: number } = {}): [RefObject<T | null>, boolean] {
  const { once = true, margin = '0px', threshold = 0.1 } = opts;
  const ref = useRef<T>(null);
  const [inView, setInView] = useState(false);
  useEffect(() => {
    const el = ref.current;
    if (!el || typeof IntersectionObserver === 'undefined') {
      setInView(true);
      return;
    }
    const io = new IntersectionObserver(
      ([e]) => {
        if (e.isIntersecting) {
          setInView(true);
          if (once) io.disconnect();
        } else if (!once) setInView(false);
      },
      { rootMargin: margin, threshold },
    );
    io.observe(el);
    // A second, plain check on scroll. The observer alone was seen to miss an element when the page
    // jumped straight to it while loading, which left the content hidden for good.
    const check = () => {
      const r = el.getBoundingClientRect();
      const seen = Math.min(r.bottom, window.innerHeight) - Math.max(r.top, 0);
      if (r.height > 0 && seen >= Math.max(1, r.height * threshold)) {
        setInView(true);
        if (once) stop();
      }
    };
    const stop = () => {
      io.disconnect();
      window.removeEventListener('scroll', check);
      window.clearTimeout(soon);
    };
    window.addEventListener('scroll', check, { passive: true });
    const soon = window.setTimeout(check, 400);
    return stop;
  }, [once, margin, threshold]);
  return [ref, inView];
}

/** Fades its content up into place the first time it comes on screen. */
export function Reveal({ children, className = '', delay = 0, as: Tag = 'div' }: { children: ReactNode; className?: string; delay?: number; as?: 'div' | 'p' | 'h2' }) {
  const [ref, inView] = useInView<HTMLElement>({ threshold: 0, margin: '0px 0px -10% 0px' });
  return (
    <Tag ref={ref as never} className={`rv${inView ? ' in' : ''} ${className}`.trim()} style={delay ? { ['--d' as string]: `${delay}ms` } : undefined}>
      {children}
    </Tag>
  );
}
