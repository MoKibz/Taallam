# Madrasa Platform (working name)

An app that connects madrasas and Quran teachers with students online, in the UK and abroad. The teacher calls the student, both see the same Quran, and the teacher marks mistakes live. Two things to learn: **reading the Quran** (Arabic with English translation and word meanings) and **hifz** (memorising).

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
| `assets/quran/` | Quran text, layout, fonts, translation, word meanings (added in batch B1) |

## Status

Planning docs only. No app code yet. Built for the Mosque & Madrassah Hackathon, 27–29 November 2026, track **Madrassah Next**.

## Run the local demo

Start Docker (on this Mac use `colima start --profile madrasa`), install the Supabase CLI and Flutter, and run these from the repository root:

```sh
supabase start
scripts/reset_seed.sh
scripts/configure_local.sh
python3 scripts/test_seed_auth.py
cd app
flutter pub get
flutter run -d macos --dart-define-from-file=.env
```

For Family, use an iOS simulator in place of macos. Android emulators reach the development machine at 10.0.2.2 instead of 127.0.0.1. Physical devices need a reachable backend. Keep all demonstrator accounts on an isolated demo backend. Accounts include amina@madrasa.test, ahmed@madrasa.test and ahmed.parent@madrasa.test. Demo password: `Madrasa-Demo-2026!`. The seed reset replaces the local project's demo data.

From app, run `flutter test` and `flutter analyze`. Use `flutter test integration_test/foundation_test.dart -d macos --dart-define-from-file=.env` to exercise the desktop login journey. For the iOS simulator also pass `--dart-define=TEST_FAMILY=true`.
