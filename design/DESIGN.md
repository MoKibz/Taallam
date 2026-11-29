# Design rules

Rules for how Madrasa Platform looks, moves and behaves. They come from web research done on 27 Nov 2026 and are labelled by how strong the evidence is: **[strong]** peer-reviewed, **[guidance]** official or well-regarded practitioner guidance, **[convention]**, **[our call]** a team decision or inference with no direct source.

The clickable prototype in `design/prototype/` applies every rule here. Flutter screens should match it.

## The one idea

**The page is the product.** When the Quran is on screen it should feel like holding the mushaf. Everything else (calls, marks, controls) stays at the edge and gets out of the way.

## 1. Reading view

| Rule | Why | Evidence |
|---|---|---|
| Show the printed Madani page at its true proportions, full-bleed, with its own margins. | It is the page children already read from. Quran.com and Tarteel both keep the 15-line page. | [convention] |
| No permanent toolbar. Controls fade out after 3 seconds and return on a tap. | Calm-technology principle: ask for the least attention possible. | [guidance] calmtech.com |
| Cream paper tone, matte. No shadow, glow or gradient on the page. | Paper-like displays are linked with comfort; the evidence on eye strain is mixed. | [convention] |
| Nothing ever covers the text. Marks sit around a word as an outline with a very light tint. | Respect for the text (adab), and the child must still read the word. | [our call] |
| No ads, popups, playful decoration or animation on the page. | Adab, and focus. | [our call] |
| Turn pages with a horizontal slide, not a page curl. The next page comes in from the left, as in a mushaf. | Cheap and smooth in Flutter (`PageView`), calm, no vestibular issues. | [guidance] |
| Offer a warm night mode: charcoal-brown and off-white, never pure black and white. | Common practice for night reading. | [our call] |

## 2. No rewards, no pressure

| Rule | Why | Evidence |
|---|---|---|
| No points, badges, streaks, leaderboards, confetti or reward sounds. | Expected rewards reliably reduce intrinsic motivation (Deci, Koestner & Ryan 1999, 128 studies). | [strong] |
| The child never sees a score, a mistake count or the word "wrong". | Reciting the Quran should not become a performance. | [our call] |
| Progress is shown as plain facts: what was read, what is next. | Informational feedback is less harmful than rewards. | [strong, mixed] |
| One muted accent colour only. No bright colours competing with the page. | Focus. | [our call] |

## 3. Mistake marks

| Rule | Why | Evidence |
|---|---|---|
| Marks appear immediately, on the exact word. | A review of 24 studies on oral reading supports immediate correction. | [strong] wing institute |
| The mark colour is a muted clay, not bright red. It is an outline, never a cross or a strike-through. | Red is read as harsher (Dukes & Albanesi 2013, adults). Evidence in children is weak, but a softer mark costs nothing. | [weak] |
| A mark fades in over 280 ms with no bounce or shake. | It should inform, not alarm. | [our call] |
| The teacher can clear a mark once the child reads the word correctly. | Marks are for the moment; the record keeps the history. | [our call] |
| Words that keep coming back show a slightly stronger outline, on the teacher's and parent's view only. | The teacher needs the pattern; the child does not need the weight. | [our call] |
| Colour is never the only signal: mark type is also written in words for the teacher and parent. | WCAG 1.4.1. | [guidance] |

**Team decision needed:** the product docs say "red box". This design uses clay `#B4553A`, which still reads as a red-family mark. If the team wants true red, change one token.

## 4. Teacher workspace

| Rule | Why | Evidence |
|---|---|---|
| Home answers three questions: who do I call next, who needs me, what is waiting for me. | Teachers want actions, not analytics (Holstein et al. 2017, 2018). | [strong] |
| "Needs attention" is a short ranked list, 3 to 5 students, each with a plain-language reason. | Real-time alerts moved teacher time to students who needed it, and those students learned more. | [strong] |
| Today is a time-ordered queue. One tap calls. | Fitts's law: the main action is big and next to the name. | [our call] |
| Desktop: list on the left, record on the right. Phone: list, then full-screen record. | Material list-detail canonical layout. | [guidance] |
| A student record reads in this order: next action, last lesson, words coming back, task, attendance, parent and consent, notes. | Recognition over recall: the teacher should not have to remember. | [our call] |
| The marking palette has 5 types, each with icon and label. | Hick's law: few choices mid-lesson. Labels tested better than icons alone (Daily.co). | [weak] |
| Bulk actions always show a count and a confirm step. | Prevents mass mistakes. | [convention] |

## 5. Calls

| Rule | Why | Evidence |
|---|---|---|
| Connecting, in call and reconnecting look different. Never drop silently; show "Reconnecting…". | Silent drops cause redials and duplicate calls. | [guidance] telnyx |
| Mute and End stay in fixed places at the bottom. Mute state is unmistakable. | Telehealth UX practice. | [weak] |
| A "parent listening" chip is always visible to the teacher and the child while a parent is listening. | Transparency when someone monitors (ICO Children's Code). | [guidance] |
| Missed calls keep a reason (no answer, dropped) and a one-tap call back. | Recognition over recall. | [our call] |
| The incoming call screen pulses softly three times, then rests. Opacity only. | Apple HIG warns against sustained oscillation. | [guidance] |
| The child's screen has no camera control at all. | Product rule: the child is never on camera. | product |

## 6. Parents

| Rule | Why | Evidence |
|---|---|---|
| A visible safety page in plain words: who can hear, what is kept, for how long. | ICO Children's Code; monitoring without feedback is disliked. | [guidance] |
| Updates are short, single column, key fact first, with a simple version that uses icons and larger text. | NN/g guidance for lower-literacy readers. | [guidance] |
| Read-aloud on every update. | Voice helps low-literacy users (Medhi-Thies 2015). | [strong] |

## 7. Proportions

The golden ratio has **no good evidence** behind it in interface design (Tractinsky et al. found no preference), so we do not use it. We use a consistent grid.

| Token | Value | Source |
|---|---|---|
| Spacing grid | 4, 8, 12, 16, 24, 32, 48 | Material 4/8dp [convention] |
| Type scale (ratio 1.25) | 13, 16, 20, 25, 31 px; body 16 with 1.5 line height | Material body-large; [convention] |
| Line length | 50–75 characters for running text | [convention] |
| Corner radius | 8, 12, 16, 28 | Material 3 shape scale |
| Touch target | 48 px minimum; 56 px for a child's main actions | Material 48dp; NN/g children ≈ 2 cm |
| Text contrast | 4.5:1 minimum; 3:1 for large text and controls | WCAG 2.2 AA |
| Phone | under 600 px: bottom bar, 2–4 destinations, one pane | Material 3 window classes |
| Desktop | 840 px and up: side rail, list-detail, supporting pane about one third | Material 3 canonical layouts |
| Translated text | allow 30–40% extra width | [convention] |

## 8. Colour

| Token | Light | Night | Use |
|---|---|---|---|
| `paper` | `#FAF8F1` | `#1B1916` | App and page background |
| `surface` | `#FFFFFF` | `#24211D` | Cards, sheets |
| `surface-2` | `#F3F0E6` | `#2C2924` | Quiet fills |
| `line` | `#E3DFD2` | `#3A362F` | Dividers |
| `ink` | `#182D25` | `#EDE6D6` | Text |
| `ink-2` | `#4B5F56` | `#B9B1A0` | Secondary text |
| `ink-3` | `#66756D` | `#968E7E` | Hints |
| `pine` | `#235940` | `#8FC2A5` | The one accent: actions, start marker |
| `gold` | `#A8894A` | `#D1B170` | End marker, small ornaments. Never on the text block |
| `clay` | `#B4553A` | `#E08B6E` | Mistake marks, missed, end call |

`ink`, `pine` and `paper` match the colours already in `app/lib/core/theme.dart`. Green and gold are a convention in Muslim visual culture, not a proven calming effect.

### Colour schemes to choose from

Feedback on the first build: green and cream is what most Quran apps use, so it looks generic. The prototype now has five schemes, switched from the round swatches in the top bar. Each has a night mode, and each passed a contrast check (text 4.5:1, accent on its own colour 4.5:1). The token names stay the same (`pine` just means "the accent"), so the Flutter theme only swaps values.

| Scheme | Accent | Second colour | Page | Feel |
|---|---|---|---|---|
| **Graphite** (default) | `#1F4E9E` blue | `#5B5A8A` | `#FAF8F3` | Neutral grey app, the page is the only warm thing |
| **Ink** | `#161615` near black | `#B7791F` ochre | `#F6F2E6` | Black on paper, like a printed book |
| **Manuscript** | `#2B3A67` indigo | `#9A7B3C` | warm paper | Old mushaf binding colours |
| **Dusk** | `#5A2A5E` plum | `#9C7D4E` | — | The most distinct from other apps |
| **Pine** | `#235940` green | gold | cream | The first version, kept for comparison |

The mistake mark stays in the clay/red family in every scheme.

**Decision (28 Nov): Manuscript by day, Pine at night.** This is the default in the prototype (the split swatch). Ink and Pine-by-day were acceptable; Graphite was rejected. The other swatches stay only for comparison and are not built.

### Faces and copy

- Pupils have a picture they choose (car, rocket, kite, boat, ball, plane, bike), never a photo. This also keeps child photos out of the app.
- Teachers have a photo. The prototype uses one AI-generated face (`prototype/assets/teacher.jpg`, from thispersondoesnotexist.com); delete the file to fall back to a silhouette.
- Copy rule: the action is the word. "Read", "Call", "Listen", "Finish". No sentence explains what a button will do. If a screen needs a paragraph, the screen is wrong.
- A running lesson can be minimised to a bubble (pupil, timer, sound wave) so the teacher can check a record or approve an update while the pupil keeps reading. The call ends only on Finish.
- "Hide from <pupil>" (hides the page for reciting from memory) appears only for hifz pupils.
- A parent has one screen: next lesson or Listen, messages with the teacher, last six lessons, the latest update. Messages are parent ↔ teacher only; there is still no chat between a teacher and a child.

## 9. Motion

All of this is achievable in Flutter with stock widgets (`AnimatedSwitcher`, `FadeTransition`, `SlideTransition`, `PageView`, `Hero`).

| Interaction | Duration | Easing (cubic-bezier) | Flutter note |
|---|---|---|---|
| Press feedback | 100 ms | `0, 0, 0, 1` | `AnimatedScale` / ink |
| Sheet or dialog opens | 300 ms in, 220 ms out | in `0.05, 0.7, 0.1, 1` · out `0.3, 0, 0.8, 0.15` | `showModalBottomSheet` with custom curve |
| Screen change | 350 ms | `0.2, 0, 0, 1` | fade-through or 24 px shared-axis slide |
| Page turn | 320 ms | `0.2, 0, 0, 1` | `PageView` |
| Mark appears | 280 ms, fade with 4% scale | `0.05, 0.7, 0.1, 1` | `FadeTransition` + `ScaleTransition` |
| Controls hide | 250 ms fade after 3 s idle | `0.2, 0, 0, 1` | `AnimatedOpacity` |
| Incoming call | 3 soft pulses of 1.6 s, then still | ease-in-out, opacity only | `AnimationController` with a repeat count |
| List appears | 30 ms stagger, 250 ms each, 8 px rise | `0.05, 0.7, 0.1, 1` | staggered `Interval`s |

Rules: animate transform and opacity only. Nothing loops forever. With reduce-motion on, every animation becomes a 120 ms crossfade (`MediaQuery.disableAnimations`, and on iOS `accessibilityFeatures.reduceMotion`).

## Things to check with real people

- A qari or scholar should look at mark colours and placement on the page.
- Test the teacher home with two real madrasa teachers; research says dashboards often miss what teachers want.
- Urdu and Arabic screens need a fluent reader. The prototype is English only.
- Whether to show a gentle wudu or bismillah prompt before a lesson is an adab choice for the team's scholars.
