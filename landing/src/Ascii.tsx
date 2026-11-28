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
    // The pointer: a soft light that follows it, and sparks it leaves behind when it moves.
    const lit = document.createElement('canvas'); // the mountain words at full strength
    const spot = document.createElement('canvas'); // the lit patch under the pointer, redrawn each frame
    const REACH = 150; // how far the light reaches, in CSS pixels
    const ptr = { x: 0, y: 0, tx: 0, ty: 0, on: 0, want: 0, sx: 0, sy: 0, fresh: true };
    let sparks: number[] = []; // x, y, sideways speed, time born
    let ink = '#000';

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
      ink = colour;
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
      lit.width = still.width;
      lit.height = still.height;
      const l = lit.getContext('2d')!;
      l.clearRect(0, 0, lit.width, lit.height);
      l.drawImage(still, 0, 0);
      // One small picture of how dark each part is, then used once to fade the words.
      const top = Math.floor(h * 0.45);
      const mw = Math.ceil(w / BLOCK), mh = Math.ceil(h / BLOCK);
      const mask = document.createElement('canvas');
      mask.width = mw;
      mask.height = mh;
      const m = mask.getContext('2d')!;
      const shade = m.createImageData(mw, mh);
      const whole = m.createImageData(mw, mh); // the same shape with no fading, for the lit copy
      for (let y = Math.floor(top / BLOCK); y < mh; y++) {
        const py = ((y + 0.5) * BLOCK) / h;
        for (let x = 0; x < mw; x++) {
          const v = mountains(((x + 0.5) * BLOCK - w / 2) / h, py);
          if (v > 0) {
            shade.data[(y * mw + x) * 4 + 3] = Math.min(255, Math.round(255 * (0.22 + 0.9 * v)));
            whole.data[(y * mw + x) * 4 + 3] = 255;
          }
        }
      }
      m.putImageData(whole, 0, 0);
      l.globalCompositeOperation = 'destination-in';
      l.drawImage(mask, 0, 0, mw, mh, 0, 0, mw * BLOCK * dpr, mh * BLOCK * dpr);
      l.globalCompositeOperation = 'source-over';
      m.putImageData(shade, 0, 0);
      s.globalCompositeOperation = 'destination-in';
      s.drawImage(mask, 0, 0, mw, mh, 0, 0, mw * BLOCK * dpr, mh * BLOCK * dpr);
      s.globalCompositeOperation = 'source-over';
      spot.width = spot.height = Math.round(REACH * 2 * dpr);
      sparks = [];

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
    const SPLASH = 3.2; // seconds from a star landing until the words have closed over again
    /** Where falling star `k` is at time `t`: how long it has been going, how long its flight is, and where it lands. */
    const fall = (k: number, t: number) => {
      const halfW = w / 2 / h;
      const period = 4.8 + 4.2 * hash(k, 1);
      const at = t + period * hash(k, 2);
      const n = Math.floor(at / period), u = at - n * period;
      const speed = 0.6 + 0.5 * hash(k + 5, n);
      const x0 = (hash(k * 7 + n, 3) * 2.5 - 1.0) * halfW;
      let end = 0.6;
      for (let pass = 0; pass < 3; pass++) end = horizon(x0 - (0.42 * (end + 0.05)) / 0.9); // where its path meets the peaks
      const flight = (end + 0.05) / (0.9 * speed);
      return { n, u, speed, x0, end, flight, life: Math.min(SPLASH, period - flight), ex: x0 - 0.42 * speed * flight };
    };

    /**
     * Where a star lands it breaks the writing: a hole opens in the words, a ripple runs outwards knocking
     * out the words it passes, and then the words close over again. Drawn by rubbing out part of the picture,
     * so it has to run before the stars and sparks are drawn on top.
     */
    const breaks = (t: number, count: number) => {
      for (let k = 0; k < count; k++) {
        const f = fall(k, t);
        const e = (f.u - f.flight) / f.life;
        if (e < 0 || e >= 1) continue;
        const big = (0.24 + 0.12 * hash(f.n, k + 21)) * h * dpr; // how far the ripple runs
        const cx = (f.ex * h + w / 2) * dpr, cy = (f.end + 0.09) * h * dpr;
        const hole = big * 0.5 * Math.min(1, e * 14) * (1 - Math.pow(e, 2.4)); // opens at once, heals slowly
        const band = Math.max(7 * dpr, big * 0.1);
        ctx.save();
        ctx.translate(cx, cy);
        ctx.scale(1, 0.7); // wider than tall, like a ripple seen from the side
        ctx.globalCompositeOperation = 'destination-out';
        if (hole > 1) {
          const g = ctx.createRadialGradient(0, 0, 0, 0, 0, hole);
          g.addColorStop(0, 'rgba(0,0,0,1)');
          g.addColorStop(0.7, 'rgba(0,0,0,1)');
          g.addColorStop(1, 'rgba(0,0,0,0)');
          ctx.fillStyle = g;
          ctx.beginPath();
          ctx.arc(0, 0, hole, 0, 6.2832);
          ctx.fill();
        }
        // Three ripples, one after another, each fainter than the last.
        for (let wave = 0; wave < 3; wave++) {
          const we = e * 1.5 - wave * 0.16;
          if (we <= 0 || we >= 1) continue;
          const ring = big * (0.15 + 0.85 * (1 - Math.pow(1 - we, 3)));
          const g = ctx.createRadialGradient(0, 0, Math.max(0, ring - band), 0, 0, ring + band);
          g.addColorStop(0, 'rgba(0,0,0,0)');
          g.addColorStop(0.5, `rgba(0,0,0,${(1 - 0.25 * wave) * (1 - we) * (1 - we)})`);
          g.addColorStop(1, 'rgba(0,0,0,0)');
          ctx.fillStyle = g;
          ctx.beginPath();
          ctx.arc(0, 0, ring + band, 0, 6.2832);
          ctx.fill();
        }
        ctx.restore();
        const reach = big + band + 2;
        dirty.push(Math.floor(cx - reach), Math.floor(cy - reach), Math.ceil(cx + reach), Math.ceil(cy + reach));
      }
    };

    /** Stars that fall across the sky. Where one lands, bits are thrown up and fall back. */
    const meteors = (t: number, count: number) => {
      for (let k = 0; k < count; k++) {
        const f = fall(k, t);
        const { n, u } = f;
        box = [Infinity, Infinity, -Infinity, -Infinity];
        if (u < f.flight) {
          const hx = f.x0 - 0.42 * f.speed * u, hy = -0.05 + 0.9 * f.speed * u;
          const len = 0.2 + 0.16 * hash(n, k + 9);
          const steps = Math.max(6, Math.round((len * h) / 15)); // about one symbol apart
          for (let j = steps; j >= 0; j--) {
            const q = j / steps;
            free(hx + 0.42 * len * q, hy - 0.9 * len * q, Math.max(1, Math.round((N - 1) * Math.pow(1 - q, 1.25))));
          }
        } else if (u < f.flight + 1.5) {
          const s = u - f.flight, e = s / 1.5;
          for (let a = 0; a < 34; a++) {
            // Each bit is thrown up and outwards, then falls back under its own weight.
            const side = (hash(a, n + k) - 0.5) * 0.7, up = 0.25 + 0.5 * hash(a + 40, n + k);
            const level = Math.round((N - 1) * (1 - e) * (0.55 + 0.45 * hash(a + 80, n)));
            free(f.ex + side * s, f.end + 0.04 - up * s + 0.6 * s * s, level);
          }
          // Whole pieces of the writing are torn loose, spin away and fade.
          const cx = (f.ex * h + w / 2) * dpr, cy = (f.end + 0.09) * h * dpr;
          const pw = 46 * dpr, ph = 17 * dpr;
          for (let a = 0; a < 12; a++) {
            const sx = cx + (hash(a + 7, n) - 0.5) * 0.2 * h * dpr, sy = cy + (hash(n, a + 13) - 0.3) * 0.08 * h * dpr;
            const vx = (hash(a + 19, n + k) - 0.5) * 0.75, vy = 0.3 + 0.5 * hash(a + 23, n + k);
            const x = sx + vx * s * h * dpr, y = sy + (-vy * s + 0.62 * s * s) * h * dpr;
            ctx.save();
            ctx.globalAlpha = Math.pow(1 - e, 1.5);
            ctx.translate(x, y);
            ctx.rotate((hash(a, n + 31) - 0.5) * 7 * s);
            ctx.drawImage(lit, sx - pw / 2, sy - ph / 2, pw, ph, -pw / 2, -ph / 2, pw, ph);
            ctx.restore();
            dirty.push(Math.floor(x - pw), Math.floor(y - pw), Math.ceil(x + pw), Math.ceil(y + pw));
          }
        }
        if (box[2] > box[0]) dirty.push(box[0], box[1], box[2], box[3]);
      }
    };

    /** The light under the pointer: nearby stars brighten and the words on the mountains show at full strength. */
    const pointerStars = () => {
      if (ptr.on < 0.02) return;
      const c0 = Math.floor((ptr.x - REACH) / CW), c1 = Math.ceil((ptr.x + REACH) / CW);
      const r0 = Math.floor((ptr.y - REACH) / CH), r1 = Math.ceil((ptr.y + REACH) / CH);
      for (let r = Math.max(0, r0); r < Math.min(rows, r1); r++) {
        for (let c = Math.max(0, c0); c < Math.min(cols, c1); c++) {
          const star = starAt(c, r);
          if (!star) continue;
          const d = Math.hypot((c + 0.5) * CW - ptr.x, (r + 0.5) * CH - ptr.y) / REACH;
          if (d >= 1 || mountains(((c + 0.5) * CW - w / 2) / h, (r + 0.5) / rows) >= 0) continue;
          put(c, r, Math.round((star + (1 - star) * (1 - d) * ptr.on + 0.3 * (1 - d) * ptr.on) * (N - 1)));
        }
      }
    };
    const pointerLight = () => {
      if (ptr.on < 0.02) return;
      const D = spot.width, x0 = Math.round(ptr.x * dpr - D / 2), y0 = Math.round(ptr.y * dpr - D / 2);
      const g = spot.getContext('2d')!;
      g.globalCompositeOperation = 'source-over';
      g.clearRect(0, 0, D, D);
      g.drawImage(lit, -x0, -y0);
      g.drawImage(lit, -x0, -y0); // twice, so the words under the light read as bold
      const fall = g.createRadialGradient(D / 2, D / 2, 0, D / 2, D / 2, D / 2);
      fall.addColorStop(0, `rgba(0,0,0,${ptr.on})`);
      fall.addColorStop(0.45, `rgba(0,0,0,${ptr.on * 0.7})`);
      fall.addColorStop(1, 'rgba(0,0,0,0)');
      g.globalCompositeOperation = 'destination-in';
      g.fillStyle = fall;
      g.fillRect(0, 0, D, D);
      // A faint warm glow behind the words, like a lantern held up to the page.
      g.globalCompositeOperation = 'destination-over';
      g.globalAlpha = 0.1 * ptr.on;
      const glow = g.createRadialGradient(D / 2, D / 2, 0, D / 2, D / 2, D / 2);
      glow.addColorStop(0, ink);
      glow.addColorStop(1, 'rgba(0,0,0,0)');
      g.fillStyle = glow;
      g.fillRect(0, 0, D, D);
      g.globalAlpha = 1;
      ctx.drawImage(spot, x0, y0);
      dirty.push(x0, y0, x0 + D, y0 + D);
    };
    /** Sparks left where the pointer has been: they drift down and fade in under a second. */
    const pointerSparks = (t: number) => {
      const LIFE = 0.9;
      const live: number[] = [];
      for (let k = 0; k < sparks.length; k += 4) {
        const age = t - sparks[k + 3];
        if (age > LIFE) continue;
        live.push(sparks[k], sparks[k + 1], sparks[k + 2], sparks[k + 3]);
        const x = sparks[k] + sparks[k + 2] * age, y = sparks[k + 1] + 14 * age + 60 * age * age;
        box = [Infinity, Infinity, -Infinity, -Infinity];
        free((x - w / 2) / h, y / h, Math.round((N - 1) * (1 - age / LIFE)));
        if (box[2] > box[0]) dirty.push(box[0], box[1], box[2], box[3]);
      }
      sparks = live;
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
      // The light eases towards the pointer instead of snapping to it.
      ptr.x += (ptr.tx - ptr.x) * 0.16;
      ptr.y += (ptr.ty - ptr.y) * 0.16;
      ptr.on += (ptr.want - ptr.on) * 0.1;
      pointerStars();

      // Put back what was under the moving parts, then draw them where they are now.
      for (let k = 0; k < dirty.length; k += 4) restore(dirty[k], dirty[k + 1], dirty[k + 2], dirty[k + 3]);
      dirty = [];
      for (const key of drawn.keys()) {
        const x = X(key % cols), y = Y(Math.floor(key / cols));
        restore(x, y, x + sw, y + sh);
      }
      const falling = halfW < 0.5 ? 3 : 7;
      pointerLight();
      breaks(t, falling);
      for (const [key, i] of next) stamp(ctx, i, key % cols, Math.floor(key / cols));
      drawn = next;
      pointerSparks(t);
      meteors(t, falling);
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

    const band = canvas.parentElement;
    const move = (e: PointerEvent) => {
      const box = canvas.getBoundingClientRect();
      ptr.tx = e.clientX - box.left;
      ptr.ty = e.clientY - box.top;
      ptr.want = 1;
      if (ptr.fresh) { // first time in: start where the pointer is, not from the corner
        ptr.x = ptr.sx = ptr.tx;
        ptr.y = ptr.sy = ptr.ty;
        ptr.fresh = false;
      }
      if (Math.hypot(ptr.tx - ptr.sx, ptr.ty - ptr.sy) > 16 && sparks.length < 4 * 60) {
        const n = sparks.length;
        sparks.push(ptr.tx + (hash(n, e.clientX) - 0.5) * 14, ptr.ty + (hash(e.clientY, n) - 0.5) * 14, (hash(n + 3, e.clientY) - 0.5) * 40, performance.now() / 1000);
        ptr.sx = ptr.tx;
        ptr.sy = ptr.ty;
      }
    };
    const leave = () => {
      ptr.want = 0;
      ptr.fresh = true;
    };
    if (!reduced && band) {
      band.addEventListener('pointermove', move);
      band.addEventListener('pointerleave', leave);
    }
    return () => {
      band?.removeEventListener('pointermove', move);
      band?.removeEventListener('pointerleave', leave);
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
    };
  }, [reduced]);

  return <canvas ref={ref} className="ascii" aria-hidden="true" />;
}
