# Madrasa landing page

A one-page site for Madrasa (working name), built with Vite, React and TypeScript.

## Run and build

```sh
cd landing
npm install
npm run dev        # local development server
npm run build      # type-check and build into dist/
npm run preview    # serve the built site
```

The build uses a relative base, so `dist/` can be served from any folder.

Add `?theme=dark` or `?theme=light` to the URL to override the system colour setting (useful for reviews and screenshots). Add `?chapter=1` … `?chapter=7` (or a hash such as `#call`) to jump straight to a part of the story.

## How the page is built

One scroll story, "Ahmed's week", stated as one message at the top and the end:

0. Hero: the message, one supporting sentence, the two buttons.
1. Saturday at the mosque (`#sat`) · 2. Home (`#home`) · 3. Wednesday call (`#call`, the live two-phone demo) · 4. After the call (`#after`) · 5. Next September, a new teacher (`#next-year`).
6. What never happens (`#safety`). 7. Pilot (`#pilot`).

On wide screens (1000px and up, motion allowed) the device sticks beside the chapter text and changes as each chapter crosses the middle of the screen. On narrow screens, and whenever reduced motion is on, each chapter shows its screen inline under its text. A chapter rail (left edge from 1180px, a floating bar of chips below that) shows where you are.

Code: `src/App.tsx` (page, rail, safety, pilot), `src/story/Story.tsx` (chapters and layout), `src/story/screens.tsx` (mock screens), `src/story/shell.tsx` (the app shell drawn in the mocks), `src/LiveDemo.tsx` (the call demo).

## The two buttons

Both targets live in `src/config.ts` and are placeholders:

- `DEMO_URL` is `'#demo'`, which scrolls to the live demo on the page. Replace it with the hosted demo URL.
- `PILOT_CONTACT` is `''`. While it is empty, "Pilot with your madrasa" scrolls to the pilot section. Put a real `mailto:` address or form URL here when there is one.

## Where the assets came from

| Asset | Source | Licence |
|---|---|---|
| `public/quran/591.webp` | Copied unchanged from `app/assets/quran/pages/591.webp`: page 591 of the King Fahd Glorious Qur’an Printing Complex Madani mushaf (Hafs) | KFGQPC usage permission (see `DISCLOSURES.md`) |
| `src/page591-boxes.json` | Derived from `app/assets/quran/pages/591.json` (quran-ws/quran-svg-elements): word ID and box kept, the word text field removed. The boxes are unchanged. | CC BY 4.0, Quran.ws; credited in the page footer |
| `public/quran/VERSION.json` | Copied from `app/assets/quran/licenses/VERSION.json` to keep the data’s provenance with it, as its licence notice asks | CC BY 4.0, Quran.ws |
| `src/icons/*.tsx` (nine icons) | Animated icons from [lucide-animated](https://lucide-animated.com), copied from its registry files. The shadcn `cn` helper was removed and `motion.` elements were switched to `m.` for `LazyMotion`. | MIT, see `src/icons/LICENSE` |
| Static icons | `lucide-react` | ISC |
| Typeface | Inter via `@fontsource-variable/inter` | SIL Open Font Licence 1.1 |
| The kite avatar | Drawn for this page in `src/bits.tsx` | Part of this project |

The only Quran content on the page is the printed page image. Quran text is never typed, generated or rendered as text. Words shown in the mock screens are crops of the same image.

All people on the page (Ahmed, Maryam, Zayd, Ustadha Amina, Ustadh Yusuf) are made up.
