import { useEffect, useRef } from 'react';
import { usePrefersReducedMotion } from './bits';

export type Scene = 'stars' | 'mountains' | 'mosque';
export const SCENES: Scene[] = ['stars', 'mountains', 'mosque'];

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

const CW = 7.2, CH = 12.5; // cell size in CSS pixels
const N = RAMP.length;
const frac = (x: number) => x - Math.floor(x);
const tri = (x: number) => Math.abs(2 * frac(x) - 1);

/** A scatter of small stars: how dense the symbol in this cell is, or 0 for empty sky. */
function starAt(c: number, r: number): number {
  if (hash(c, r) <= 0.986) return 0;
  const kind = hash(r + 31, c + 17);
  return kind > 0.72 ? 0.67 : kind > 0.4 ? 0.58 : 0.12; // a star, a small cross, or a far point
}
const twinkles = (c: number, r: number) => hash(c + 3, r + 5) > 0.6;

// Three mountain ridges, far to near: where the skyline sits, how tall the peaks are, how dark the rock is.
const RIDGES = [
  { base: 0.74, amp: 0.3, f: 0.62, shift: 0.3, ink: 0.2 },
  { base: 0.86, amp: 0.24, f: 0.9, shift: 2.15, ink: 0.4 },
  { base: 0.97, amp: 0.2, f: 1.3, shift: 4.4, ink: 0.62 },
] as const;
function peaks(k: number, px: number): number {
  const x = px * RIDGES[k].f + RIDGES[k].shift;
  return 0.62 * tri(x) + 0.24 * tri(x * 2.3 + 0.4) + 0.1 * tri(x * 5.9 + 1.7) + 0.04 * tri(x * 13.1);
}
const skyline = (k: number, px: number) => RIDGES[k].base - RIDGES[k].amp * peaks(k, px);
function mountains(px: number, py: number, c: number, r: number): number {
  for (let k = RIDGES.length - 1; k >= 0; k--) {
    const top = skyline(k, px);
    if (py < top) continue;
    const d = py - top, ink = RIDGES[k].ink;
    if (d < 0.017) return clamp(ink + 0.36); // the skyline itself, drawn firmly
    const height = peaks(k, px);
    if (k < 2 && height > 0.62 && d < (height - 0.62) * 0.16 * (0.7 + 0.6 * tri(px * 23))) return 0.04; // snow
    const away = skyline(k, px + 0.006) > top; // slopes facing away from the light
    const hatch = away && (c + r) % 3 === 0 ? 0.2 : 0;
    return clamp(ink * (0.12 + 0.88 * Math.exp(-d * 12)) + hatch);
  }
  return -1;
}

/** Everything that never moves. Drawn once. */
function stillValue(scene: Scene, px: number, py: number, halfW: number, c: number, r: number): number {
  if (scene === 'stars') return twinkles(c, r) ? 0 : starAt(c, r);
  if (scene === 'mountains') {
    const m = mountains(px, py, c, r);
    return m >= 0 ? m : twinkles(c, r) ? 0 : starAt(c, r);
  }
  const S = Math.min(0.31, halfW * 0.38);
  const ground = 0.9;
  const solid = shrine((px - (halfW - S * 1.05)) / S, (ground - py) / S);
  if (solid >= 0) return solid;
  if (py > ground) return hash(Math.floor(px * 90), Math.floor(py * 160)) > 0.72 ? 0.2 : 0.05; // the paved square
  return haze(px, py, 0) * smooth(0.3, 1.0, py) * 0.36;
}

/**
 * A field of plain symbols that draws a scene. Decorative: hidden from assistive technology.
 *
 * Kept cheap on purpose. The scene itself is drawn once. Only the few things that move (falling stars,
 * twinkles, birds) are redrawn, and only in the handful of cells they touch.
 */
export function Ascii({ scene }: { scene: Scene }) {
  const ref = useRef<HTMLCanvasElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx) return;
    let raf = 0, last = 0, visible = true, w = 0, h = 0, dpr = 1, cols = 0, rows = 0, sw = 0, sh = 0;
    const sheet = document.createElement('canvas'); // one stamp per symbol, opacity baked in
    const still = document.createElement('canvas'); // the parts that never move
    let twinklers: number[] = []; // cell, then brightness, for each star that twinkles
    let drawn = new Map<number, number>(); // cells the moving parts covered last time
    let next = new Map<number, number>();

    const X = (c: number) => Math.round(c * CW * dpr);
    const Y = (r: number) => Math.round(r * CH * dpr);
    const stamp = (target: CanvasRenderingContext2D, i: number, c: number, r: number) =>
      target.drawImage(sheet, i * sw, 0, sw, sh, X(c), Y(r), sw, sh);
    const put = (c: number, r: number, i: number) => {
      if (i < 1 || c < 0 || r < 0 || c >= cols || r >= rows) return;
      const key = r * cols + c;
      if ((next.get(key) ?? 0) < i) next.set(key, Math.min(N - 1, i));
    };
    const cellOf = (px: number, py: number): [number, number] => [Math.floor((px * h + w / 2) / CW), Math.floor((py * h) / CH)];

    const build = () => {
      sw = Math.ceil(CW * dpr);
      sh = Math.floor(CH * dpr);
      sheet.width = sw * N;
      sheet.height = sh;
      const g = sheet.getContext('2d')!;
      g.fillStyle = getComputedStyle(canvas).color;
      g.font = `${12 * dpr}px ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`;
      g.textBaseline = 'top';
      for (let i = 1; i < N; i++) {
        g.globalAlpha = 0.45 + 0.55 * (i / (N - 1));
        g.fillText(RAMP[i], i * sw, 0);
      }

      still.width = canvas.width;
      still.height = canvas.height;
      const s = still.getContext('2d')!;
      const halfW = w / 2 / h;
      twinklers = [];
      for (let r = 0; r < rows; r++) {
        const py = (r + 0.5) / rows;
        for (let c = 0; c < cols; c++) {
          const px = ((c + 0.5) * CW - w / 2) / h;
          const i = Math.round(stillValue(scene, px, py, halfW, c, r) * (N - 1));
          if (i > 0) stamp(s, i, c, r);
          if (scene !== 'mosque' && twinkles(c, r) && starAt(c, r) && (scene === 'stars' || mountains(px, py, c, r) < 0)) {
            twinklers.push(r * cols + c, starAt(c, r));
          }
        }
      }
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(still, 0, 0);
      drawn.clear();
    };

    /** Stars that fall across the sky, each ending in a small burst. */
    const meteors = (t: number, count: number, lowest: number) => {
      const halfW = w / 2 / h;
      for (let k = 0; k < count; k++) {
        const period = 3.2 + 4.2 * hash(k, 1);
        const at = t + period * hash(k, 2);
        const n = Math.floor(at / period), u = at - n * period;
        const speed = 0.6 + 0.5 * hash(k + 5, n);
        const x0 = (hash(k * 7 + n, 3) * 2.5 - 1.0) * halfW;
        const end = lowest * (0.45 + 0.55 * hash(k + n * 3, 4));
        const flight = (end + 0.05) / (0.9 * speed);
        if (u < flight) {
          const hx = x0 - 0.42 * speed * u, hy = -0.05 + 0.9 * speed * u;
          const len = 0.2 + 0.16 * hash(n, k + 9);
          for (let j = 0; j <= 44; j++) {
            const f = j / 44;
            const [c, r] = cellOf(hx + 0.42 * len * f, hy - 0.9 * len * f);
            const i = Math.max(1, Math.round((N - 1) * Math.pow(1 - f, 1.25)));
            put(c, r, i);
            if (j < 6) put(c + 1, r, i - 3);
          }
        } else if (u < flight + 0.55) {
          const e = (u - flight) / 0.55;
          const ex = x0 - 0.42 * speed * flight, ey = end;
          const i = Math.round((N - 1) * (1 - e) * 0.85);
          for (let a = 0; a < 12; a++) {
            const reach = (0.01 + 0.05 * e) * (0.7 + 0.6 * hash(a, n + k));
            const [c, r] = cellOf(ex + Math.cos(a * 0.5236) * reach, ey + Math.sin(a * 0.5236) * reach * 0.8);
            put(c, r, i);
          }
        }
      }
    };

    const tick = (time: number) => {
      const t = time / 1000;
      const halfW = w / 2 / h;
      next = new Map();
      if (scene === 'mosque') {
        if (halfW >= 0.5) {
          for (const [bx, by, bs] of BIRDS) {
            if (Math.abs(bx) < 0.52) continue; // keep the air behind the headline clear
            const reach = 0.02 * bs + 0.014;
            const [c0, r0] = cellOf(bx * halfW - reach, by - reach);
            const [c1, r1] = cellOf(bx * halfW + reach, by + reach);
            for (let r = r0; r <= r1; r++) {
              for (let c = c0; c <= c1; c++) {
                const v = birds(((c + 0.5) * CW - w / 2) / h, (r + 0.5) / rows, halfW, t);
                if (v > 0) put(c, r, Math.round(v * (N - 1)));
              }
            }
          }
        }
      } else {
        for (let k = 0; k < twinklers.length; k += 2) {
          const key = twinklers[k];
          const glow = 0.5 + 0.5 * Math.sin(t * 1.4 + key * 0.37);
          put(key % cols, Math.floor(key / cols), Math.round((twinklers[k + 1] + 0.35) * glow * (N - 1)));
        }
        meteors(t, scene === 'stars' ? 7 : 3, scene === 'stars' ? 1 : 0.6);
      }

      const bw = sw, bh = sh;
      for (const key of drawn.keys()) { // put back what was under the moving parts
        const x = X(key % cols), y = Y(Math.floor(key / cols));
        ctx.clearRect(x, y, bw, bh);
        ctx.drawImage(still, x, y, bw, bh, x, y, bw, bh);
      }
      for (const [key, i] of next) stamp(ctx, i, key % cols, Math.floor(key / cols));
      drawn = next;
    };

    const size = () => {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = canvas.clientWidth;
      h = canvas.clientHeight;
      if (!w || !h) return;
      canvas.width = Math.round(w * dpr);
      canvas.height = Math.round(h * dpr);
      cols = Math.ceil(w / CW);
      rows = Math.ceil(h / CH);
      build();
      tick(reduced ? 2400 : performance.now());
    };
    const loop = (time: number) => {
      raf = requestAnimationFrame(loop);
      if (!visible || time - last < 32) return; // about 30 frames a second
      last = time;
      tick(time);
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
