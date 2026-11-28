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

/** The parts of a scene that never move (-1 where the cell is animated instead). Drawn once. */
function fixedValue(scene: Scene, px: number, py: number, halfW: number): number {
  if (scene !== 'mosque') return -1;
  const S = Math.min(0.31, halfW * 0.38);
  const cx = halfW - S * 1.05; // stands at the right, clear of the phones
  const ground = 0.9;
  const solid = shrine((px - cx) / S, (ground - py) / S);
  if (solid >= 0) return solid;
  if (py > ground) return hash(Math.floor(px * 90), Math.floor(py * 160)) > 0.72 ? 0.2 : 0.05; // the paved square
  return -1;
}

/** The parts that drift: haze, stars, birds. */
function movingValue(scene: Scene, px: number, py: number, t: number, halfW: number): number {
  if (scene === 'clouds') {
    const fade = smooth(0.22, 0.85, py);
    return fade ? haze(px, py, t) * fade * 0.95 : 0;
  }

  if (scene === 'stars') {
    if (py <= 0.12) return 0;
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

  const bird = birds(px, py, halfW, t);
  if (bird > 0) return bird;
  const fade = smooth(0.3, 1.0, py);
  return fade ? haze(px, py, t) * fade * 0.36 : 0;
}

const CW = 4.25, CH = 7.6; // cell size in CSS pixels
const N = RAMP.length;

/**
 * A field of plain symbols that draws a scene. Decorative: hidden from assistive technology.
 *
 * Kept cheap on purpose: each symbol is stamped from a small pre-drawn sheet instead of being set as
 * text, the still parts of the scene are drawn once, and the slow haze is refreshed a few rows at a
 * time (every sixth row per tick) so no single frame does much work. Only the birds redraw every tick.
 */
export function Ascii({ scene }: { scene: Scene }) {
  const ref = useRef<HTMLCanvasElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx) return;
    let raf = 0, last = 0, visible = true, w = 0, h = 0, dpr = 1, cols = 0, rows = 0, colour = '';
    const sheet = document.createElement('canvas'); // one stamp per symbol, opacity baked in
    const still = document.createElement('canvas'); // the parts that never move
    let moving = new Uint8Array(0); // 1 where a cell is animated
    let sw = 0, sh = 0;

    const buildSheet = () => {
      sw = Math.ceil(CW * dpr);
      sh = Math.floor(CH * dpr); // never taller than a row, so rows can be refreshed on their own
      sheet.width = sw * N;
      sheet.height = sh;
      const s = sheet.getContext('2d')!;
      s.fillStyle = colour;
      s.font = `${7 * dpr}px ui-monospace, SFMono-Regular, Menlo, Consolas, monospace`;
      s.textBaseline = 'top';
      for (let i = 1; i < N; i++) {
        s.globalAlpha = 0.35 + 0.65 * (i / (N - 1));
        s.fillText(RAMP[i], i * sw, 0);
      }
    };
    const X = (c: number) => Math.round(c * CW * dpr);
    const Y = (r: number) => Math.round(r * CH * dpr);
    const stamp = (target: CanvasRenderingContext2D, i: number, c: number, r: number) =>
      target.drawImage(sheet, i * sw, 0, sw, sh, X(c), Y(r), sw, sh);

    const buildStill = () => {
      still.width = canvas.width;
      still.height = canvas.height;
      const s = still.getContext('2d')!;
      moving = new Uint8Array(cols * rows);
      const halfW = w / 2 / h;
      for (let r = 0; r < rows; r++) {
        const py = (r + 0.5) / rows;
        for (let c = 0; c < cols; c++) {
          const v = fixedValue(scene, ((c + 0.5) * CW - w / 2) / h, py, halfW);
          if (v < 0) { moving[r * cols + c] = 1; continue; }
          const i = Math.round(v * (N - 1));
          if (i > 0) stamp(s, i, c, r);
        }
      }
    };

    /** Redraw one block of cells: rows r0..r1 and columns c0..c1 (end not included). */
    const region = (t: number, r0: number, r1: number, c0: number, c1: number) => {
      r0 = Math.max(0, r0); r1 = Math.min(rows, r1); c0 = Math.max(0, c0); c1 = Math.min(cols, c1);
      if (r0 >= r1 || c0 >= c1) return;
      const x = X(c0), y = Y(r0), bw = Math.min(canvas.width, X(c1)) - x, bh = Math.min(canvas.height, Y(r1)) - y;
      if (bw <= 0 || bh <= 0) return;
      ctx.clearRect(x, y, bw, bh);
      ctx.drawImage(still, x, y, bw, bh, x, y, bw, bh);
      const halfW = w / 2 / h;
      for (let r = r0; r < r1; r++) {
        const py = (r + 0.5) / rows;
        const row = r * cols;
        for (let c = c0; c < c1; c++) {
          if (!moving[row + c]) continue;
          const v = movingValue(scene, ((c + 0.5) * CW - w / 2) / h, py, t, halfW);
          const i = Math.round(v * (N - 1));
          if (i > 0) stamp(ctx, i, c, r);
        }
      }
    };
    const drawAll = (time: number) => region(time / 1000, 0, rows, 0, cols);

    const EVERY = 6;
    let phase = 0;
    const tick = (time: number) => {
      const t = time / 1000;
      for (let r = phase; r < rows; r += EVERY) region(t, r, r + 1, 0, cols);
      phase = (phase + 1) % EVERY;
      const halfW = w / 2 / h;
      if (scene !== 'mosque' || halfW < 0.5) return;
      for (const [bx, by, bs] of BIRDS) { // the birds flap, so their small patches are redrawn whole
        if (Math.abs(bx) < 0.52) continue;
        const reach = 0.02 * bs + 0.014;
        const c = (bx * halfW * h + w / 2) / CW, r = by * rows;
        const dc = (reach * h) / CW + 1, dr = reach * rows + 1;
        region(t, Math.floor(r - dr), Math.ceil(r + dr), Math.floor(c - dc), Math.ceil(c + dc));
      }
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
      colour = getComputedStyle(canvas).color;
      buildSheet();
      buildStill();
      drawAll(performance.now());
    };
    const loop = (time: number) => {
      raf = requestAnimationFrame(loop);
      if (!visible || time - last < 100) return;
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
