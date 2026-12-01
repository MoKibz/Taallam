# Ta'allam pitch: resources and how it was made

Everything used to make the pitch deck, the script and the cue cards. Written for teammates and other agents.
Last updated: 29 November 2026.

## Files in this folder

| File | What it is |
|---|---|
| `Fable pitch v4.pptx` | Current deck. Seven slides, Morph transitions. Presenter notes hold the full script and the sources. |
| `Taallam cue cards.docx` | Ten A5 cue cards, one per speaking part, key words highlighted, each tagged with the judging criterion it scores. Current script. |
| `Fable pitch v4 script.docx` | Longer script: what is on screen, what to say, background for questions, likely judge questions. |
| `Fable pitch v3.pptx`, `v2`, `Fable pitch.pptx` | Earlier versions, kept for comparison. Not current. |
| `Taallam Hackathon Pitch.pptx`, `Presenter script.docx` | The team's own earlier deck and script. Not made by this process. |
| `source/` | The scripts and images that generate the files above. See "How to rebuild". |

## Source documents (the facts come from these)

All in `/Users/khubaibshakh/Downloads/` unless stated.

- `Taallam UK Market Research Revised.docx`: **authoritative** for prices, allowances, interview findings, competitors and pilot prerequisites.
- `Upright_Presentation_and_Business_Brief (1).docx`: the six-part structure and timings, the Golden Circle opening, interview detail (self-reported figures), partnership notes. Its prices (£14.99, £39, £79, first month free) are **superseded**.
- `Madrasa Platform — UK Market Research Template.pdf`: the older template. Superseded.
- `/Volumes/ZX20/Madrasa Device Builds/Demo screenshot kit/` (`native/` and `framed/`): real screens from the prototype. Every person shown is made up.
- `Taallama-App-Icon.zip`: the current logo pack (`source/img/logo.png` comes from it).

## Facts the deck relies on

Prices (monthly, proposed, not yet tested with a paying school):

| Plan | Price | Teachers | Pupils | Live hours |
|---|---|---|---|---|
| Individual Free | Free | 1 | 5 | 7.5 |
| Individual Go | US$4.99 | 1 | 10 | 28 |
| Individual Pro | US$14.99 | 1 | 30 | 90 |
| Madrasa Starter | £69 | 5 | 150 | 375 |
| Madrasa Pro | £179 | 15 | 450 | 1,125 |
| Madrasa Enterprise | from £349 | 30 | 900 | 2,250 at base |

- A school shares pupils and live hours across its teachers. Only online lessons use live hours.
- Starter is 46p per pupil a month when full. Pro is about 40p.
- The "about 1% of fees" line: Luton Central Mosque advertises £40 per weekday pupil a month; 450 pupils is £18,000; Pro is £179. An illustration only.
- Evidence: three exploratory interviews and one exhibitor conversation at the Expo. **No paying customer, no pilot, no signed partner.**
- Interview figures (about 500 pupils, about 2,000 taught) are self-reported and unchecked. People are described by role, not name.
- The quoted lines on slide 3 are the team's notes of what was said, not word-for-word.
- **Written for the deck, not from research:** "100 UK madrasas" by year 3 and "UK and abroad" by year 5. Confirm or change.

## Judging rubric (from the organiser's page, read 29 November 2026)

Out of 100:

- Problem relevance and community value: 30
- Working prototype and product quality: 25
- Technical execution: 20
- Cultural fit, accessibility and trust: 15
- Presentation and pilot readiness: 10

Track line: "Hand teachers time back." The track question: "Can you save a teacher an hour a week and help a child keep up?" Challenge 2 asks teams to "take a register, fix a mistake and send a sample message to a parent". We have not measured any time saving; the pilot is meant to.

## Web sources

- Judging criteria and prize terms: https://mosqueexpo.com/hackathon/
- Madrassah Next track brief: https://mosqueexpo.com/hackathon/madrassah-next/
- Census 2021, religion in England and Wales (ONS): https://www.ons.gov.uk/peoplepopulationandcommunity/culturalidentity/religion/bulletins/religionenglandandwales/census2021
- Luton Central Mosque madrasa fees: https://lutoncentralmosque.org/services/madrassa/
- IBEAMS prices: https://www.ibeuk.org/pricing/
- IlmFlow prices: https://ilmflow.co.uk/#pricing
- Qutor: https://qutor.com/faqs
- e-maktab: https://e-maktab.co.uk/
- Quraniya: https://quraniya.com/ · SAHAB AI: https://sahab-ai.com/en/ · Tehfiz: https://tehfiz.com/ · Labbaik: https://uselabbaik.com/quran-companion · Tarteel: https://tarteel.ai/blog/introducing-mistake-detection/
- DfE code of practice for out-of-school settings: https://www.gov.uk/government/publications/keeping-children-safe-in-out-of-school-settings-code-of-practice
- ICO Children's Code: https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/age-appropriate-design-a-code-of-practice-for-online-services/
- Safar Academy branches: https://www.safaracademy.org/branches/ · East London Mosque evening madrasah: https://www.eastlondonmosque.org.uk/elm-evening-madrasah · Edinburgh Central Mosque classes: https://edmosque.org/online-classes/
- Project safety rules: https://github.com/kas021/Madhouse/blob/main/docs/06-safety.md
- Project disclosures: https://github.com/kas021/Madhouse/blob/main/DISCLOSURES.md

Design references (looked at for style only; nothing was downloaded or copied):

- SlidesCarnival animated templates: https://www.slidescarnival.com/tag/animated (the Morph style)
- Simon Sinek's Golden Circle ("start with why"), named in the brief as the method for slide 1
- Apple keynote "bento" summary: blocks shown one at a time, then together

## Tools and libraries

| Tool | Version | Licence | Used for |
|---|---|---|---|
| pptxgenjs | 4.0.1 | MIT | Generates the .pptx |
| JSZip | 3.10.2 | MIT or GPL-3.0-or-later | Adds the Morph transitions and fade-ins to the slide XML |
| docx | 9.16.2 | MIT | Generates the script and cue card .docx files |
| ffmpeg | 9.0.2 | LGPL/GPL | Cut the white background from the framed phone screenshots; cropped the logo |
| Node.js | 22 | MIT | Runs the scripts |
| Microsoft PowerPoint and Word | installed | commercial | Rendered each file to PDF to check the layout |
| Anthropic pptx skill, `apply_theme.js` | bundled with Claude | n/a | Writes the theme colours into the deck |

Fonts: Calibri (deck), Arial (documents). Both ship with Office.
Made with Claude Code (model: Claude Fable 5.2). No AI wrote Quran text; the Quran page in the screenshots is the app's licensed mushaf artwork, unaltered.

These deck tools are **not** listed in the repository's `DISCLOSURES.md`, because the deck is outside the repo. If the deck is part of the hackathon submission, add them there.

## How to rebuild

The scripts were written in `/tmp/taallam-deck` (which may be wiped) and copied to `source/`.

```bash
cd "/Users/khubaibshakh/Downloads/Taallam pitch/source"
npm install pptxgenjs jszip docx
NODE_PATH="$PWD/node_modules" node build.js "../Fable pitch v5.pptx"
node cards-doc.js "../Taallam cue cards.docx"
node script-doc.js "../Fable pitch v4 script.docx"
```

- `build.js` builds the deck. It needs `apply_theme.js` from the Anthropic pptx skill; the path is at the top of the file and is specific to this Mac. Without it, comment out the `applyTheme` call and the theme colours fall back to Office defaults.
- `build.js` reads its presenter notes from `build-v3.js`, so keep both files together.
- `NO_ANIM=1 node build.js out.pptx` writes a copy with no transitions, for exporting to PDF.
- Shapes named `!!orb`, `!!phone` and `!!block1` to `!!block5` are matched by Morph between slides. Keep those names if you edit in PowerPoint.
- Morph needs PowerPoint 2019 or Microsoft 365. Elsewhere it falls back to a fade.

## Not verified

- The Morph motion and fade-ins were never watched in slideshow mode; only static exports were checked.
- The later pages of `Fable pitch v4 script.docx` were not viewed after the last layout change.
- The cue cards total five minutes on paper. Nobody has timed them aloud.
