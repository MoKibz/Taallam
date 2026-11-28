# Madrasa Platform (working name)

An app that connects madrasas and Quran teachers with students online, in the UK and abroad. The teacher calls the student, both see the same Quran, and the teacher marks mistakes live. Two things to learn: **reading the Quran** (printed Arabic with English verse translation) and **hifz** (memorising).

![Flow chart](madrasa-platform-flow.png)

## Where things are

| Path | What |
|---|---|
| `AGENTS.md` | Start here if you are a coding agent (or a new teammate) |
| `docs/` | Product, flows, features, data model, architecture, safety, hackathon, build plan |
| `madrasa-platform-flow.png` / `.pdf` | One-picture summary |
| `DISCLOSURES.md` | Every library and data source used, with its licence |
| `app/` | Flutter app (created in batch B0) |
| `supabase/` | Database migrations, seed data, edge functions (created in batch B0) |
| `app/assets/quran/` | Licensed Madani pages, word coordinates, English verse translations and notices |

## Status

Flutter runs the teacher workspace on macOS and the family workspace on iOS and Android. The invitation-only browser edition exposes both roles. The [product brief](BRIEF.md) describes the working lessons and pilot limits. The [acceptance report](docs/verification.md) records device, media and access checks.

## Using the workspaces

Pupils open **Read** for their assigned passage or tap a printed word under **Go over** to practise it. Tap the page to bring the reader controls back. The picture in the top corner opens account and learning options.

Parents can listen during a live lesson, see the last six lessons and switch the latest approved update between **Full** and **Simple**. The home screen shows whether a lesson has a scheduled time. A task due date is a homework deadline.

Teachers start from **Today**. **Call** opens an online lesson and **In person** opens a lesson at the mosque. The down arrow on a phone or **Workspace** on desktop keeps the current lesson open while the teacher looks up another record. The floating call control returns to the same lesson. **Finish** opens grading and the next assignment. On desktop, the arrow keys turn pages, M mutes the microphone and 1–5 select a type in the word marking menu.

## Run the local demo

Start Docker (on this Mac use `colima start --profile madrasa`), install the Supabase CLI and Flutter, and run these from the repository root:

```sh
docker context use colima-madrasa
supabase start --exclude studio,imgproxy,logflare,vector,storage-api,supavisor,mailpit,postgres-meta
scripts/reset_seed.sh
scripts/configure_local.sh
python3 scripts/test_seed_auth.py
cd app
flutter pub get
flutter run -d macos --dart-define-from-file=.env
```

Run `scripts/serve_calls_local.sh` in a second terminal for online calls and device-code exchange. In-person lessons use the same marking tools.

For Family, use an iOS simulator in place of macos. Android emulators reach the development machine at 10.0.2.2 instead of 127.0.0.1. The local call script advertises Mac loopback for the Mac and iOS Simulator. Use the invited OVH build for calls from Android or separate devices. Physical devices need a reachable backend. Keep all demonstrator accounts on an isolated demo backend. Accounts include amina@madrasa.test, ahmed@madrasa.test and ahmed.parent@madrasa.test. Demo password: `Madrasa-Demo-2026!`. The seed reset replaces the local project's demo data.

From app, run `flutter test` and `flutter analyze`. Use `flutter test integration_test/foundation_test.dart -d macos --dart-define-from-file=.env` to exercise the desktop login journey. For the iOS simulator also pass `--dart-define=TEST_FAMILY=true`.
