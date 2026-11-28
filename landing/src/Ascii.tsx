import { useEffect, useRef } from 'react';
import { usePrefersReducedMotion } from './bits';

export type Scene = 'mosque' | 'stars' | 'clouds';
export const SCENES: Scene[] = ['mosque', 'stars', 'clouds'];

// Plain symbols only, lightest to heaviest. Never letters, so nothing here can read as text.
const RAMP = ' .,:;~!+*=#%@';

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

/**
 * A domed shrine on an eight-sided base with a small open pavilion in front, drawn from simple shapes.
 * X is measured from the centre of the main dome, Y is height above the ground, both in units of the
 * base's half-width. Returns how dense the symbol should be (0..1), or -1 where there is nothing.
 */
function shrine(X: number, Y: number): number {
  if (Y < 0) return -1;

  // The pavilion stands in front, to the left.
  const k = 0.34, x = (X + 0.7) / k, y = Y / k, ax0 = Math.abs(x);
  if (ax0 < 0.82 && y < 1.75) {
    if (y >= 1.58) return ax0 < 0.02 ? 1 : -1; // finial
    if (y >= 0.92) {
      const h = (y - 0.92) / 0.6;
      const w = 0.44 * Math.sqrt(clamp(1 - h * h));
      if (ax0 < w) return clamp(0.5 + 0.4 * (0.5 + 0.5 * Math.cos((x / w + 0.45) * 1.6)) + (ax0 > w - 0.06 ? 0.2 : 0));
    } else if (y >= 0.74) {
      if (ax0 < 0.42) return 0.6;
    } else if (y >= 0.62) {
      return 1; // roof
    } else {
      const bay = 0.27, i = Math.round(x / bay - 0.5) + 0.5, wx = x - i * bay; // bays between columns
      if (Math.abs(Math.abs(wx) - bay / 2) < 0.028) return 0.92; // column
      if (y > 0.44 && Math.hypot(wx, y - 0.44) > bay / 2 - 0.028) return 0.82; // arch spandrel
      return 0.07; // open bay, in shadow
    }
  }

  const ax = Math.abs(X);
  if (Y >= 1.13) return Y < 1.27 && (ax < 0.012 || (Y > 1.19 && Y < 1.225 && ax < 0.03)) ? 1 : -1; // finial

  if (Y >= 0.64) { // dome, slightly pointed, lit from the upper left
    const h = (Y - 0.64) / 0.5;
    const w = 0.41 * Math.sqrt(clamp(1 - Math.pow(h, 1.85))) * (1 + 0.05 * Math.sin(h * Math.PI));
    if (ax > w) return -1;
    const u = clamp(X / w, -1, 1);
    const light = 0.5 + 0.5 * Math.cos((u + 0.45) * 1.6);
    const rib = Math.abs(Math.sin(Math.asin(u) * 5)) < 0.1 ? -0.14 : 0;
    return clamp(0.48 + 0.44 * light * (0.7 + 0.3 * h) + rib + (ax > w - 0.022 ? 0.22 : 0));
  }

  if (Y >= 0.47) { // drum with a ring of small windows
    if (ax > 0.36) return -1;
    if (Y > 0.612 || Y < 0.492) return 0.96;
    const i = Math.round(X / 0.09), wx = X - i * 0.09;
    const win = Math.abs(wx) < 0.021 && Y > 0.52 && (Y < 0.572 || Math.hypot(wx, Y - 0.572) < 0.021);
    return win ? 0.1 : 0.66 - 0.2 * (ax / 0.36);
  }

  if (ax > 1) return -1;
  if (Y > 0.435) return 1; // parapet
  const side = ax > 0.48; // the angled faces of the octagon recede
  if (Math.abs(ax - 0.48) < 0.008) return 0.97;
  const shade = side ? 0.5 : 0.74;
  const per = side ? 0.104 : 0.137;
  const fx = side ? ax - 0.74 : X;
  const i = Math.round(fx / per), wx = fx - i * per;
  if (Y > 0.2) { // tiled upper wall, a row of arched windows
    if (Y < 0.214) return 0.96;
    const r = per * 0.27, top = 0.36;
    if (Math.abs(wx) < r && Y > 0.245 && (Y < top || Math.hypot(wx, Y - top) < r)) return 0.12;
    return shade + 0.12 * hash(Math.floor(X * 60), Math.floor(Y * 60));
  }
  // marble lower wall, with the door in the middle
  if (!side && (Y < 0.125 ? ax < 0.055 : Math.hypot(X, Y - 0.125) < 0.055)) return 0.08;
  if (Math.abs(wx) > per / 2 - 0.006 || Math.abs(Y - 0.1) < 0.006) return shade - 0.05; // marble panel joints
  return shade - 0.22;
}

// Birds over the square: position in the sky (x in units of the band's half-width, y from the top), and size.
const BIRDS = [
  [-0.86, 0.2, 1], [-0.62, 0.33, 0.8], [-0.44, 0.26, 0.7], [-0.2, 0.17, 0.9], [0.05, 0.3, 0.7], [0.22, 0.22, 0.8],
  [0.4, 0.38, 0.6], [0.5, 0.16, 1], [0.63, 0.3, 0.8], [0.74, 0.21, 1.1], [0.86, 0.34, 0.9], [0.93, 0.14, 1.2],
  [-0.74, 0.42, 0.6], [0.3, 0.44, 0.6],
] as const;

function birds(px: number, py: number, halfW: number, t: number): number {
  if (halfW < 0.5) return 0; // no room beside the words on a phone
  for (let i = 0; i < BIRDS.length; i++) {
    const [bx, by, bs] = BIRDS[i];
    if (Math.abs(bx) < 0.52) continue; // keep the air behind the headline clear
    const size = 0.02 * bs;
    const dx = (px - bx * halfW - 0.012 * Math.sin(t * 0.3 + i * 1.7)) / size;
    if (Math.abs(dx) > 1) continue;
    const dy = (py - by - 0.006 * Math.sin(t * 0.4 + i)) / size;
    const flap = 0.55 * Math.sin(t * 1.6 + i * 2.1); // wings up, then down
    if (Math.abs(dy + Math.abs(dx) * flap - 0.1) < 0.2) return 0.9 - 0.3 * Math.abs(dx);
  }
  return 0;
}

function value(scene: Scene, px: number, py: number, t: number, halfW: number): number {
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

  // mosque: clouds behind, the shrine on the right of the square, birds in the air
  const S = Math.min(0.31, halfW * 0.38);
  const cx = halfW - S * 1.05; // stands at the right, clear of the phones
  const ground = 0.9;
  const solid = shrine((px - cx) / S, (ground - py) / S);
  if (solid >= 0) return solid;
  if (py > ground) return hash(Math.floor(px * 90), Math.floor(py * 160)) > 0.72 ? 0.2 : 0.05; // the paved square
  const bird = birds(px, py, halfW, t);
  if (bird > 0) return bird;
  return haze(px, py, t) * smooth(0.3, 1.0, py) * 0.36;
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
    const CW = 4.25, CH = 7.6;

    const draw = (time: number) => {
      const t = time / 1000;
      ctx.clearRect(0, 0, w, h);
      ctx.fillStyle = getComputedStyle(canvas).color;
      ctx.font = `7px ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`;
      ctx.textBaseline = 'top';
      const cols = Math.ceil(w / CW), rows = Math.ceil(h / CH);
      for (let r = 0; r < rows; r++) {
        const py = (r + 0.5) / rows;
        for (let c = 0; c < cols; c++) {
          const px = ((c + 0.5) * CW - w / 2) / h;
          const v = value(scene, px, py, t, w / 2 / h);
          const i = Math.round(v * (RAMP.length - 1));
          if (i <= 0) continue;
          ctx.globalAlpha = 0.35 + 0.65 * v;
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
