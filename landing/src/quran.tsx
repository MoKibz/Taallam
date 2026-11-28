import type { CSSProperties, ReactNode } from 'react';
import boxes from './page591-boxes.json';

// The only Quran content on this site is the printed page image (591.webp) from
// app/assets/quran/pages/. The word boxes say where each word sits on that image.
// The text field was removed from the copy: words are never typed or rendered as text.

const PAGE_URL = `${import.meta.env.BASE_URL}quran/591.webp`;
const [, , VW, VH] = boxes.viewBox.split(' ').map(Number);

type Box = { id: string; x1: number; y1: number; x2: number; y2: number };
const byId = new Map<string, Box>(
  boxes.words.map((w) => {
    const [id, , x1, y1, x2, y2] = w as [string, number, number, number, number, number];
    return [id, { id, x1, y1, x2, y2 }];
  }),
);

export function wordBox(id: string): Box {
  const b = byId.get(id);
  if (!b) throw new Error(`No word box for ${id}`);
  return b;
}

/** Centre of a word in percent of the page, for placing the touch indicator. */
export function wordCentre(id: string) {
  const b = wordBox(id);
  return { x: ((b.x1 + b.x2) / 2 / VW) * 100, y: ((b.y1 + b.y2) / 2 / VH) * 100 };
}

function boxStyle(b: Box): CSSProperties {
  return {
    left: `${(b.x1 / VW) * 100}%`,
    top: `${(b.y1 / VH) * 100}%`,
    width: `${((b.x2 - b.x1) / VW) * 100}%`,
    height: `${((b.y2 - b.y1) / VH) * 100}%`,
  };
}

export type SheetMark = { id: string; on: boolean; repeat?: boolean };

/** The page image with mark outlines placed on words by word ID. */
export function QuranSheet({ marks, label, children }: { marks: SheetMark[]; label: string; children?: ReactNode }) {
  return (
    <div className="qsheet">
      <img src={PAGE_URL} alt={label} width={1380} height={2200} draggable={false} decoding="async" />
      {marks.map((m) => (
        <span
          key={m.id}
          className={`qw${m.on ? ' mark' : ''}${m.repeat ? ' rep' : ''}`}
          style={boxStyle(wordBox(m.id))}
          aria-hidden="true"
        />
      ))}
      {children}
    </div>
  );
}

/** One printed word cropped from the page image. Height in px. */
export function WordCrop({ id, height = 34 }: { id: string; height?: number }) {
  const b = wordBox(id);
  const pad = 2;
  const bw = b.x2 - b.x1 + pad * 2;
  const bh = b.y2 - b.y1 + pad * 2;
  const s = height / bh;
  return (
    <span
      className="wordcrop"
      role="img"
      aria-label={`Printed word ${id} from the page`}
      style={{
        width: bw * s,
        height: bh * s,
        backgroundImage: `url(${PAGE_URL})`,
        backgroundSize: `${VW * s}px ${VH * s}px`,
        backgroundPosition: `${-(b.x1 - pad) * s}px ${-(b.y1 - pad) * s}px`,
      }}
    />
  );
}
