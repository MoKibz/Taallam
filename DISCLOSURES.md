# Disclosures

Hackathon rule: teams must disclose prior work and public libraries. Add a row whenever you add a library, font, dataset or service.

## Prior work

- Planning documents in `docs/` and the flow chart, written before the build day. No app code was written before the event.

## Foundation

| Name | Purpose | Licence |
|---|---|---|
| Flutter, Dart, Flutter localizations, flutter_test, integration_test and go_router | Application runtime, navigation, accessibility and device tests | BSD-3-Clause |
| flutter_riverpod / Riverpod | App state | MIT |
| supabase_flutter and Supabase CLI | Auth, database and development stack | MIT |
| PostgreSQL | Student records and access policies | PostgreSQL Licence |
| intl | Localised formatting | BSD-3-Clause |
| flutter_lints | Static checks | BSD-3-Clause |
| shared_preferences | Keep the native demo invitation in app-private preferences until it expires | BSD-3-Clause |
| Material Icons | Interface controls, teacher silhouette and six of the seven pupil pictures. The kite is drawn in Flutter for this app. | Apache-2.0 |
| Colima, Lima, Docker CLI | Isolated local backend environment | MIT (Colima), Apache-2.0 (Lima and Docker CLI) |

Package versions and transitive dependencies are recorded in the application lockfile. The seed accounts and their records were created for this demo.

## Reader sources approved for the implementation

| Name | Purpose | Licence and notices |
|---|---|---|
| King Fahd Complex Madani Hafs digital vector edition | Printed page artwork | King Fahd Complex software and educational usage permission for its digital vector edition. [Usage rights](https://qurancomplex.gov.sa/mushaf-printing) |
| quran-ws/quran-svg-elements v2.0.0 | Word groups and indexes for the printed edition | CC BY 4.0 on the decomposition and index. Printed ink remains credited to King Fahd Complex. [Versioned release](https://github.com/quran-ws/quran-svg-elements/releases/tag/v2.0.0) |
| Translation by Talal Itani, ClearQuran.com | English verse translation | CC BY-ND 4.0, with publisher permission for unchanged text conversion and splitting. [Publisher download and terms](https://clearquran.com/download/) |
| librsvg | Render source page artwork at asset preparation time | LGPL-2.1-or-later |
| libwebp / cwebp | Lossless page image compression during conversion | BSD-3-Clause |
| LiveKit server, livekit_client | Development call service and Flutter media client | Apache-2.0 |
| uuid | Generate client mark and lesson IDs | MIT |
| supabase-js | Server-side identity management in the pupil device-code exchange | MIT |
| flutter_tts | Parent updates read aloud using device voices | MIT |

## Hosted demo and verification

| Name | Purpose | Licence |
|---|---|---|
| Supabase self-host distribution and Edge Runtime | Backend deployment and functions | Apache-2.0 (distribution), MIT (Edge Runtime) |
| Supabase Auth and Realtime | Authentication and shared lesson events | MIT (Auth), Apache-2.0 (Realtime) |
| PostgREST | Database API | MIT |
| nginx | HTTPS and service routing | BSD-2-Clause |
| PyYAML and Docker Compose | Prepare and run the isolated demo services | MIT and Apache-2.0 |
| Playwright, LiveKit JavaScript SDK, esbuild | Browser and media verification with fictional participants | Apache-2.0, Apache-2.0 and MIT |
| OVHcloud and Cloudflare DNS | Demo hosting and domain routing | Hosted services under their provider terms |

Quran Foundation Content API supplies online English word meanings and the Saheeh International translation (resource 20) under the [Developer Terms](https://api-docs.quran.com/legal/developer-terms/). API responses remain transient and are excluded from source control.

## Landing page (`landing/`)

| Name | Purpose | Licence |
|---|---|---|
| React, React DOM | Landing page UI | MIT |
| Vite, @vitejs/plugin-react | Landing page build and preview | MIT |
| TypeScript | Type checking for the landing page | Apache-2.0 |
| @types/react, @types/react-dom | Type definitions | MIT |
| motion (with framer-motion, motion-dom, motion-utils) | Scroll-linked effects and the animated icons | MIT |
| lucide-animated (pqoqubbw/icons) | Nine animated icon components, copied into `landing/src/icons/` with their licence | MIT |
| Ta’allam logo (`landing/public/logo.png`, `favicon.png`) | Brand mark in the landing page header, footer and browser tab | Supplied by the team |
| lucide-react | Static icons | ISC |
| Inter via @fontsource-variable/inter | Typeface | SIL Open Font Licence 1.1 |
| Quran page 591 image and word boxes | The live demo: the image is copied unchanged from `app/assets/quran/pages/`; the word boxes are a copy of `591.json` with the text field removed. Credited in the page footer. | Artwork: King Fahd Complex usage permission. Word boxes: quran-ws/quran-svg-elements, CC BY 4.0 |
