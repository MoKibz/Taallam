# Ta’allam team starter

## Present the demo

Open **Fable pitch v4.pptx** in PowerPoint and start Slide Show. Use **Taallam cue cards.docx** for the speaking parts and **Fable pitch v4 script.docx** for longer explanations and judge questions. **Taallam UK Market Research Revised.docx** is the pricing reference. **RESOURCES.md** records sources and qualifications. All pupils and marketplace reviews in the demo are fictional.

Try https://madrasa.khubaib.me/ before presenting. If the hosted build or access is unavailable, use the local setup below. For an offline presentation open the included screenshot gallery and the saved slides. The hosted demo can differ from this branch.

## Get the same beta

    git clone --branch codex/team-beta https://github.com/kas021/Madhouse.git
    cd Madhouse

The starter kit also includes a full source snapshot. Start with README.md, then docs/ui-review-setup.md for required tools, local services, fictional accounts and platform launchers. Run the database reset only against a disposable local demo database. The app is in app/, the database and functions in supabase/, and the website in landing/. For the website run npm ci and npm run dev from landing/. For richer fictional directory listings see scripts/seed_marketplace_showcase.sh and use a local demo database.

## Three-minute rehearsal

1. Open Teacher as Amina. In Register, mark Ahmed present, correct to late and show the edit history.
2. Open Updates, write a short note for Ahmed’s parent, preview and approve it. Open Parent as Samira and read the update.
3. Open Student as Ahmed and use Recap to practise the marked line. The reader uses licensed text and saved word positions.
4. If time allows, browse providers as Ahmed. Switch to Samira, choose eligible child Safa and request a place. Open Joining requests on the teacher side.
5. For calls use separate clients, one per role. Only the teacher sends video. The pupil sends audio and the parent listens silently. Rehearse before going live.

## Where to find details

- docs/product-handoff.md and docs/marketplace.md cover role permissions and enrolment.
- docs/04-data-model.md and docs/05-architecture.md explain storage, live events and word IDs.
- docs/06-safety.md and DISCLOSURES.md cover safeguards, licences and prior work.
- docs/verification.md and docs/hackathon-readiness.md record checks and limitations.

Proposed prices are hypotheses. Recording and the separate Mac-only voice-following experiment are outside this demo. Live deployment administration and signing require individual access from the owner.
