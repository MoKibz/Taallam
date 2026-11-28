import { useEffect, useRef } from 'react';
import { usePrefersReducedMotion } from './bits';

export type Scene = 'mosque' | 'stars' | 'clouds';
export const SCENES: Scene[] = ['mosque', 'stars', 'clouds'];

// Plain symbols only, lightest to heaviest. Never letters, so nothing here can read as text.
const RAMP = ' .:;+*#%';

const clamp = (v: number, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const smooth = (a: number, b: number, v: number) => {
  const t = clamp((v - a) / (b - a));
  return t * t * (3 - 2 * t);
};
const hash = (x: number, y: number) => {
  const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453;
  return s - Math.floor(s);
};

/** Slow drifting haze, 0..1. */
function haze(x: number, y: number, t: number) {
  const X = x * 3.2, Y = y * 4.5;
  const a = Math.sin(X * 1.3 + t * 0.11 + Math.sin(Y * 1.1 - t * 0.07) * 1.8);
  const b = Math.sin(X * 2.9 - t * 0.09 + Math.sin(Y * 2.3 + X * 0.9) * 1.4);
  const c = Math.sin(Y * 3.1 + t * 0.05 + Math.sin(X * 4.7 + t * 0.03) * 1.1);
  return clamp(0.5 + 0.28 * a + 0.17 * b + 0.1 * c);
}

/** One domed building with arches and a minaret. x is measured from its centre, y runs 0 (top) to 1 (ground). */
function building(x: number, y: number, s: number): number {
  const X = x / s;
  const Y = 1 - (1 - y) / s; // scale about the ground line
  const ground = 0.9;
  if (Y > ground) return 0;
  let v = 0;
  // hall
  if (Math.abs(X) < 0.3 && Y > 0.64) {
    v = 1;
    // arches cut out of the hall
    const k = Math.round(X / 0.12);
    const ax = X - k * 0.12;
    if (Math.abs(k) <= 2) {
      const top = 0.74;
      const inArch = Y > top ? Math.abs(ax) < 0.036 : Math.hypot(ax, Y - top) < 0.036;
      if (inArch && Y > top - 0.04) v = 0.12;
    }
  }
  // dome, drawn slightly pointed
  const dy = Y - 0.64;
  if (dy <= 0) {
    const r = 0.19;
    const w = r * Math.sqrt(clamp(1 - (dy / (r * 1.25)) ** 2));
    if (Math.abs(X) < w && dy > -r * 1.25) v = 1;
    if (Math.abs(X) < 0.012 && Y > 0.33 && Y < 0.42) v = 1; // finial
  }
  // minaret
  const mx = X - 0.42;
  if (Y > 0.3) {
    if (Math.abs(mx) < 0.028) v = 1;
    if (Math.abs(mx) < 0.05 && Y > 0.45 && Y < 0.475) v = 1; // balcony
  } else if (Y > 0.2) {
    if (Math.abs(mx) < ((Y - 0.2) / 0.1) * 0.03) v = 1; // cap
  }
  return v;
}

function value(scene: Scene, px: number, py: number, t: number, col: number, row: number): number {
  const fade = smooth(0.22, 0.85, py);
  if (scene === 'clouds') return haze(px, py, t) * fade * 0.95;

  if (scene === 'stars') {
    const n = 3.6;
    const gx = px * n + 0.5, gy = py * n;
    const ix = Math.floor(gx), iy = Math.floor(gy);
    const x = gx - ix - 0.5, y = gy - iy - 0.5;
    const d1 = Math.max(Math.abs(x), Math.abs(y));
    const d2 = (Math.abs(x) + Math.abs(y)) * Math.SQRT1_2;
    const star = Math.min(d1, d2); // union of a square and the same square turned 45 degrees
    const line = 1 - smooth(0.03, 0.11, Math.abs(star - 0.31));
    const inner = 1 - smooth(0.015, 0.05, Math.abs(Math.max(d1, d2) - 0.2));
    const pulse = 0.55 + 0.45 * Math.sin(t * 0.5 + hash(ix, iy) * 6.283);
    return clamp(Math.max(line, inner * 0.6) * pulse) * smooth(0.12, 0.7, py);
  }

  // mosque: haze behind, two buildings in front, a few faint stars above
  const far = building(px + 0.6, py, 0.5);
  const near = building(px - 0.52, py, 0.72);
  const solid = Math.max(near, far * 0.8);
  if (solid > 0.5) return clamp(solid * (0.74 + 0.26 * hash(col, row)));
  const mist = haze(px, py, t) * smooth(0.45, 1.0, py) * 0.7;
  const sky = py < 0.5 && hash(col * 1.7, row * 2.3) > 0.992 ? 0.22 + 0.12 * Math.sin(t + col) : 0;
  return Math.max(mist, sky, solid);
}

/** A field of plain symbols that draws a scene. Decorative: hidden from assistive technology. */
export function Ascii({ scene }: { scene: Scene }) {
  const ref = useRef<HTMLCanvasElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx) return;
    let raf = 0, last = 0, visible = true, w = 0, h = 0;
    const CW = 8.4, CH = 15;

    const draw = (time: number) => {
      const t = time / 1000;
      ctx.clearRect(0, 0, w, h);
      ctx.fillStyle = getComputedStyle(canvas).color;
      ctx.font = `13px ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`;
      ctx.textBaseline = 'top';
      const cols = Math.ceil(w / CW), rows = Math.ceil(h / CH);
      for (let r = 0; r < rows; r++) {
        const py = (r + 0.5) / rows;
        for (let c = 0; c < cols; c++) {
          const px = ((c + 0.5) * CW - w / 2) / h;
          const v = value(scene, px, py, t, c, r);
          const i = Math.round(v * (RAMP.length - 1));
          if (i <= 0) continue;
          ctx.globalAlpha = 0.28 + 0.72 * v;
          ctx.fillText(RAMP[i], c * CW, r * CH);
        }
      }
      ctx.globalAlpha = 1;
    };

    const size = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.clientWidth;
      h = canvas.clientHeight;
      canvas.width = Math.round(w * dpr);
      canvas.height = Math.round(h * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      draw(performance.now());
    };
    const loop = (time: number) => {
      raf = requestAnimationFrame(loop);
      if (!visible || time - last < 80) return; // about 12 frames a second
      last = time;
      draw(time);
    };

    const ro = new ResizeObserver(size);
    ro.observe(canvas);
    const io = new IntersectionObserver(([e]) => (visible = e.isIntersecting));
    io.observe(canvas);
    size();
    if (!reduced) raf = requestAnimationFrame(loop);
    return () => {
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
    };
  }, [scene, reduced]);

  return <canvas ref={ref} className="ascii" aria-hidden="true" />;
}
