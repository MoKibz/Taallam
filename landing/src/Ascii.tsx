import { useEffect, useRef } from 'react';
import { usePrefersReducedMotion } from './bits';

// The sky is drawn with two marks only, lightest to heaviest: the Arabic zero as a point, then the Arabic star.
const RAMP = [' ', '٠', '٠', '٠', '٠', '٠', '٠', '٭', '٭', '٭', '٭', '٭', '٭'];

// The mountains are written in these words. Ordinary Arabic words about learning, chosen by hand:
// learn, teacher, pupil, lesson, school, book, pen, letter, reading, memorising, mosque, home, family.
// No Quran text and no mushaf marks: hard rule 8 keeps Quran text out of anything typed or generated.
const WORDS = ['تعلم', 'معلم', 'طالب', 'درس', 'مدرسة', 'كتاب', 'قلم', 'حرف', 'قراءة', 'حفظ', 'مسجد', 'بيت', 'أسرة'];
const ARABIC = `'Geeza Pro', 'Noto Naskh Arabic', 'Segoe UI', Tahoma, sans-serif`;

const clamp = (v: number, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const hash = (x: number, y: number) => {
  const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453;
  return s - Math.floor(s);
};

const CW = 11, CH = 15; // cell size in CSS pixels
const N = RAMP.length;
const frac = (x: number) => x - Math.floor(x);
const tri = (x: number) => Math.abs(2 * frac(x) - 1);

/** A scatter of small stars: how dense the symbol in this cell is, or 0 for empty sky. */
function starAt(c: number, r: number): number {
  if (hash(c, r) <= 0.978) return 0;
  const kind = hash(r + 31, c + 17);
  return kind > 0.72 ? 0.67 : kind > 0.4 ? 0.58 : 0.12; // a star, a small cross, or a far point
}
const twinkles = (c: number, r: number) => hash(c + 3, r + 5) > 0.6;

// Three mountain ridges, far to near: where the skyline sits, how tall the peaks are, how dark the rock is.
const RIDGES = [
  { base: 0.8, amp: 0.25, f: 1.45, shift: 0.3, ink: 0.2 },
  { base: 0.9, amp: 0.22, f: 2.0, shift: 2.15, ink: 0.4 },
  { base: 1.0, amp: 0.19, f: 2.7, shift: 4.4, ink: 0.62 },
] as const;
function peaks(k: number, px: number): number {
  const x = px * RIDGES[k].f + RIDGES[k].shift;
  return 0.62 * tri(x) + 0.24 * tri(x * 2.3 + 0.4) + 0.1 * tri(x * 5.9 + 1.7) + 0.04 * tri(x * 13.1);
}
const skyline = (k: number, px: number) => RIDGES[k].base - RIDGES[k].amp * peaks(k, px);
function mountains(px: number, py: number): number {
  for (let k = RIDGES.length - 1; k >= 0; k--) {
    const top = skyline(k, px);
    if (py < top) continue;
    const d = py - top, ink = RIDGES[k].ink;
    if (d < 0.017) return clamp(ink + 0.36); // the skyline itself, drawn firmly
    const height = peaks(k, px);
    if (k < 2 && height > 0.62 && d < (height - 0.62) * 0.16 * (0.7 + 0.6 * tri(px * 23))) return 0.04; // snow
    const away = skyline(k, px + 0.006) > top; // slopes facing away from the light
    return clamp(ink * (0.5 + 0.5 * Math.exp(-d * 8)) + (away ? 0.12 : 0));
  }
  return -1;
}

/** Where the mountains meet the sky at this point: the highest of the three skylines. */
const horizon = (px: number) => Math.min(skyline(0, px), skyline(1, px), skyline(2, px));

/** The stars that do not twinkle (the mountains are written separately, in words). */
function stillValue(px: number, py: number, c: number, r: number): number {
  const m = mountains(px, py);
  return m >= 0 ? 0 : twinkles(c, r) ? 0 : starAt(c, r);
}

/**
 * A night sky over mountains, with the mountains written in Arabic words, with stars falling onto the peaks. Decorative: hidden from assistive technology.
 *
 * Kept cheap on purpose. The scene itself is drawn once. Only the few things that move (falling stars
 * and twinkles) are redrawn, and only in the handful of cells they touch.
 */
export function Ascii() {
  const ref = useRef<HTMLCanvasElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    const canvas = ref.current;
    const ctx = canvas?.getContext('2d');
    if (!canvas || !ctx) return;
    let raf = 0, visible = true, w = 0, h = 0, dpr = 1, cols = 0, rows = 0, sw = 0, sh = 0;
    const sheet = document.createElement('canvas'); // one stamp per symbol, opacity baked in
    const still = document.createElement('canvas'); // the parts that never move
    let twinklers: number[] = []; // cell, then brightness, for each star that twinkles
    let drawn = new Map<number, number>(); // cells the moving parts covered last time
    let next = new Map<number, number>();
    let dirty: number[] = []; // x, y, width, height of what each falling star covered last time
    let box = [0, 0, 0, 0];

    const X = (c: number) => Math.round(c * CW * dpr);
    const Y = (r: number) => Math.round(r * CH * dpr);
    const stamp = (target: CanvasRenderingContext2D, i: number, c: number, r: number) =>
      target.drawImage(sheet, i * sw, 0, sw, sh, X(c), Y(r), sw, sh);
    const put = (c: number, r: number, i: number) => {
      if (i < 1 || c < 0 || r < 0 || c >= cols || r >= rows) return;
      const key = r * cols + c;
      if ((next.get(key) ?? 0) < i) next.set(key, Math.min(N - 1, i));
    };
    /** A stamp anywhere on the picture, not snapped to the grid, so falling stars glide instead of stepping. */
    const free = (px: number, py: number, i: number) => {
      if (i < 1) return;
      const x = Math.round((px * h + w / 2) * dpr - sw / 2), y = Math.round(py * h * dpr - sh / 2);
      ctx.drawImage(sheet, Math.min(N - 1, i) * sw, 0, sw, sh, x, y, sw, sh);
      box = [Math.min(box[0], x), Math.min(box[1], y), Math.max(box[2], x + sw), Math.max(box[3], y + sh)];
    };
    const restore = (x0: number, y0: number, x1: number, y1: number) => {
      const x = Math.max(0, x0), y = Math.max(0, y0);
      const bw = Math.min(canvas.width, x1) - x, bh = Math.min(canvas.height, y1) - y;
      if (bw <= 0 || bh <= 0) return;
      ctx.clearRect(x, y, bw, bh);
      ctx.drawImage(still, x, y, bw, bh, x, y, bw, bh);
    };

    const build = () => {
      sw = Math.ceil(CW * dpr);
      sh = Math.floor(CH * dpr);
      sheet.width = sw * N;
      sheet.height = sh;
      const g = sheet.getContext('2d')!;
      g.fillStyle = getComputedStyle(canvas).color;
      g.font = `${12.5 * dpr}px ${ARABIC}`;
      g.textBaseline = 'middle';
      g.textAlign = 'center';
      for (let i = 1; i < N; i++) {
        g.globalAlpha = 0.45 + 0.55 * (i / (N - 1));
        g.fillText(RAMP[i], i * sw + sw / 2, sh * 0.46);
      }

      still.width = canvas.width;
      still.height = canvas.height;
      const s = still.getContext('2d')!;
      // The mountains: rows of whole words, then faded by how dark each part of the picture is.
      const colour = getComputedStyle(canvas).color;
      const ROW = 17, BLOCK = 4;
      s.clearRect(0, 0, still.width, still.height);
      s.save();
      s.scale(dpr, dpr);
      s.fillStyle = colour;
      s.font = `13px ${ARABIC}`;
      s.textBaseline = 'middle';
      s.textAlign = 'left';
      const widths = WORDS.map((word) => s.measureText(word).width);
      for (let row = Math.floor((h * 0.45) / ROW); row * ROW < h; row++) {
        let x = -40 * hash(row, 7), n = 0;
        while (x < w) {
          const k = Math.floor(hash(row * 13 + n++, 3) * WORDS.length) % WORDS.length;
          s.fillText(WORDS[k], x, row * ROW + ROW / 2);
          x += widths[k] + 7;
        }
      }
      s.restore();
      // One small picture of how dark each part is, then used once to fade the words.
      const top = Math.floor(h * 0.45);
      const mw = Math.ceil(w / BLOCK), mh = Math.ceil(h / BLOCK);
      const mask = document.createElement('canvas');
      mask.width = mw;
      mask.height = mh;
      const m = mask.getContext('2d')!;
      const shade = m.createImageData(mw, mh);
      for (let y = Math.floor(top / BLOCK); y < mh; y++) {
        const py = ((y + 0.5) * BLOCK) / h;
        for (let x = 0; x < mw; x++) {
          const v = mountains(((x + 0.5) * BLOCK - w / 2) / h, py);
          if (v > 0) shade.data[(y * mw + x) * 4 + 3] = Math.min(255, Math.round(255 * (0.22 + 0.9 * v)));
        }
      }
      m.putImageData(shade, 0, 0);
      s.globalCompositeOperation = 'destination-in';
      s.drawImage(mask, 0, 0, mw, mh, 0, 0, mw * BLOCK * dpr, mh * BLOCK * dpr);
      s.globalCompositeOperation = 'source-over';

      twinklers = [];
      for (let r = 0; r < rows; r++) {
        const py = (r + 0.5) / rows;
        for (let c = 0; c < cols; c++) {
          const px = ((c + 0.5) * CW - w / 2) / h;
          const i = Math.round(stillValue(px, py, c, r) * (N - 1));
          if (i > 0) stamp(s, i, c, r);
          if (twinkles(c, r) && starAt(c, r) && mountains(px, py) < 0) {
            twinklers.push(r * cols + c, starAt(c, r));
          }
        }
      }
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(still, 0, 0);
      drawn.clear();
      dirty = [];
    };

    /** Stars that fall across the sky and burst where they meet the mountains. */
    const meteors = (t: number, count: number) => {
      const halfW = w / 2 / h;
      for (let k = 0; k < count; k++) {
        const period = 3.2 + 4.2 * hash(k, 1);
        const at = t + period * hash(k, 2);
        const n = Math.floor(at / period), u = at - n * period;
        const speed = 0.6 + 0.5 * hash(k + 5, n);
        const x0 = (hash(k * 7 + n, 3) * 2.5 - 1.0) * halfW;
        let end = 0.6;
        for (let pass = 0; pass < 3; pass++) end = horizon(x0 - (0.42 * (end + 0.05)) / 0.9); // where its path meets the peaks
        const flight = (end + 0.05) / (0.9 * speed);
        box = [Infinity, Infinity, -Infinity, -Infinity];
        if (u < flight) {
          const hx = x0 - 0.42 * speed * u, hy = -0.05 + 0.9 * speed * u;
          const len = 0.2 + 0.16 * hash(n, k + 9);
          const steps = Math.max(6, Math.round((len * h) / 15)); // about one symbol apart
          for (let j = steps; j >= 0; j--) {
            const f = j / steps;
            free(hx + 0.42 * len * f, hy - 0.9 * len * f, Math.max(1, Math.round((N - 1) * Math.pow(1 - f, 1.25))));
          }
        } else if (u < flight + 0.55) {
          const e = (u - flight) / 0.55, out = 1 - (1 - e) * (1 - e); // quick at first, then settling
          const ex = x0 - 0.42 * speed * flight, ey = end;
          const i = Math.round((N - 1) * (1 - e) * 0.85);
          for (let a = 0; a < 12; a++) {
            const reach = (0.01 + 0.05 * out) * (0.7 + 0.6 * hash(a, n + k));
            free(ex + Math.cos(a * 0.5236) * reach, ey + Math.sin(a * 0.5236) * reach * 0.8, i);
          }
        }
        if (box[2] > box[0]) dirty.push(box[0], box[1], box[2], box[3]);
      }
    };

    const tick = (time: number) => {
      const t = time / 1000;
      const halfW = w / 2 / h;
      next = new Map();
      for (let k = 0; k < twinklers.length; k += 2) {
        const key = twinklers[k];
        const glow = 0.5 + 0.5 * Math.sin(t * 1.4 + key * 0.37);
        put(key % cols, Math.floor(key / cols), Math.round((twinklers[k + 1] + 0.35) * glow * (N - 1)));
      }

      // Put back what was under the moving parts, then draw them where they are now.
      for (let k = 0; k < dirty.length; k += 4) restore(dirty[k], dirty[k + 1], dirty[k + 2], dirty[k + 3]);
      dirty = [];
      for (const key of drawn.keys()) {
        const x = X(key % cols), y = Y(Math.floor(key / cols));
        restore(x, y, x + sw, y + sh);
      }
      for (const [key, i] of next) stamp(ctx, i, key % cols, Math.floor(key / cols));
      drawn = next;
      meteors(t, halfW < 0.5 ? 3 : 7);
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
      if (visible) tick(time);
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
  }, [reduced]);

  return <canvas ref={ref} className="ascii" aria-hidden="true" />;
}
