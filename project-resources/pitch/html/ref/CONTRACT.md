# Ta'allam HTML deck: build contract

We are converting an 11-slide PowerPoint pitch into a custom HTML presentation that must impress hackathon judges.
Three agents work in parallel on separate files. This contract is how the pieces fit. Do not change it; do not edit another agent's files.

Root folder: `/Users/khubaibshakh/Downloads/Taallam pitch/html/`

## References (read these first)

- `ref/slides.pdf`: the 11 slides as they look in PowerPoint. This is the layout and content reference. Page N = slide N.
- `ref/build8.js`: the generator of that deck. Every slide's exact text, order and positions are in it (inches on a 10 x 5.625 in canvas). **Multiply inches by 160 to get stage pixels.** Text marked `**like this**` is the accent-coloured bold phrase. `s.addNotes(...)` is presenter notes: not shown on the slide.
- `img/`: `logo.png` (320x320, the brand mark, rust and gold on transparent), `teacher-register.png` (1400x1106), `cut-parent-home.png`, `cut-student-quran-homework.png`, `cut-parent-simple-update.png` (624x1300 phone cut-outs, transparent background).
- `js/icons.js`: `window.ICONS.<Name>` = inline SVG string (stroke icons, `currentColor`, size `1em`). Names are the `Lu...` names used in `build8.js`.

## Hard rules (not negotiable)

1. **All slide text stays exactly as in `build8.js`.** Same words, same order, same accent phrases. Do not add, reword or drop text. Do not add new claims, numbers, taglines or names.
2. (Updated 29 Nov at the team's request: the background now uses single isolated Arabic alphabet letters on a checkerboard, never adjacent, so it cannot spell anything. Everything else in this rule still holds.) **No Quran text, no Arabic text, no generated religious text anywhere**, including in ASCII art and backgrounds. ASCII effects use plain symbols only, from this set: `. : - = + * # % / \ | _ ~ < > [ ] ( ) o x 0 1` and space. No letters that form words.
3. Use the existing images only. Do not draw fake app screens. Do not alter the logo artwork (you may animate, mask, scale, glow and clip it).
4. Fully offline: no CDN, no web fonts, no external requests, no libraries. Vanilla HTML, CSS and JS. Must work when `index.html` is opened from `file://` in Chrome and Safari (so no `fetch`, no ES module imports).
5. Colour is strict black and white with two brand accents. Nothing else.
6. Respect `prefers-reduced-motion`: content must still be fully visible.

## Stage and theme

- The stage is a fixed **1600 x 900 px** box, scaled by the engine to fit the window (letterboxed, centred). Slides lay themselves out in absolute stage pixels.
- CSS variables (defined by the engine on `:root`):
  `--ink:#111111; --paper:#FFFFFF; --rust:#96420A; --gold:#E3A63B; --grey:#9A9A9A; --soft:#5F5F5F; --panel:#F3F1EC; --line:#DDD9D0;`
- Font: `font-family: Calibri, "Helvetica Neue", Helvetica, Arial, sans-serif` (variable `--font`). PowerPoint point sizes convert to px as **pt x 2.22** (e.g. 22pt title is about 49px, 13pt body about 29px).
- Slides alternate themes exactly as in the PDF: `black` (ink background, white text, gold accent) or `white` (paper background, ink text, rust accent).

## File ownership

| File | Owner |
|---|---|
| `index.html`, `css/deck.css`, `js/engine.js` | ENGINE agent |
| `js/slides-a.js` (slides 1 to 6) | SLIDES-A agent |
| `js/slides-b.js` (slides 7 to 11) | SLIDES-B agent |
| `js/icons.js`, `img/*`, `ref/*` | already made, read-only |

`index.html` loads, in order: `css/deck.css`, `js/icons.js`, `js/slides-a.js`, `js/slides-b.js`, `js/engine.js`.

## Slide registration (slides files)

```js
(window.TAALLAM_SLIDES = window.TAALLAM_SLIDES || []).push({
  n: 2,                 // slide number, 1 to 11 (engine sorts by n)
  id: 'why',            // short unique id
  theme: 'white',       // 'black' | 'white'
  title: 'Our why',     // the small top-left title; '' for slides 1 and 11
  html: `...`,          // inner HTML of the slide (do NOT include the title or the corner logo)
  css: `...`,           // optional. Every selector MUST start with .slide[data-id="why"]
  onEnter(el) {},       // optional. Called each time the slide becomes active (after builds are reset)
  onLeave(el) {},       // optional. Stop timers / rAF loops here
});
```

What the ENGINE provides around your `html`:

- The wrapper: `<section class="slide theme-black|theme-white" data-id="..." data-n="...">`, 1600x900, `position:absolute; inset:0; overflow:hidden`. It gets class `active` while shown.
- The small title, rendered by the engine at left 96px, top 67px, about 49px bold (`.slide-title`). It animates in first.
- The corner logo, rendered by the engine top-right (centre about x 1466, y 100, about 100px), on a white disc on black slides, with its own animation. **Not** on slides 1 and 11, which place their own big logo.
- The background: the engine paints the slide background colour and an animated ASCII canvas behind your content. **Do not set a full-slide background colour in your slide**; panels and cards may have their own fills.
- Builds: any element with `data-build="k"` (k = 1, 2, 3...) starts hidden and is revealed in order of k after the slide enters, staggered automatically (same k = same moment). The engine adds class `in` to reveal. Default motion is a fade with a small rise. Choose another motion with `data-fx="left|right|up|scale|blur|wipe|pop"`.
  - Pressing Right / Space / click while builds are still playing completes them instantly; the next press goes to the next slide.
  - Order the builds as the `builds.push({ groups: [...] })` line for that slide in `build8.js` does.
- Helper classes available to slides (defined in `css/deck.css`):
  - `.accent` : accent colour + bold (gold on black slides, rust on white slides).
  - `.ico` : wraps an icon SVG; set `font-size` to size it.
  - `.label` : small spaced-out uppercase label (about 24px, bold, letter-spacing 0.3em, accent colour).
  - `.count` with `data-count-to="5"` and optional `data-prefix` / `data-suffix`: the engine counts the number up when the element is revealed. The final text must equal the deck text.
  - `.phone` : on an `<img>` of a phone cut-out, adds a soft float animation and drop shadow.
- `window.TAALLAM.icon('LuSchool')` returns the SVG string (same as `window.ICONS.LuSchool`).

Slides may add their own extra motion in their scoped `css` (keyframes named with the slide id as prefix), triggered from `.slide.active` or from `.in`. Be ambitious: staggered rows, drawn lines, counting numbers, dots filling, cards flipping in, phones sliding up, a highlighted row sweeping in. Keep text readable and never moving while it is being read.

## Quality bar

Think Apple keynote meets the Uber pitch deck: big, calm, black and white, one accent, precise motion with good easing (`cubic-bezier(.2,.8,.2,1)`), nothing bouncy or cheap. The judges must be wowed in the first three seconds and never distracted after that.
