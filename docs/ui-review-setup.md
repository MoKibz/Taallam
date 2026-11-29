# Local UI review

Run the commands from the repository root on a Mac with Flutter, Docker, the Supabase CLI and LiveKit Server installed. Native targets also need Xcode and CocoaPods. Use a separate signed-in client for each person in a call. For example, run the teacher on Mac, the pupil in the iPhone simulator and the parent in a browser. These clients share the same local database.

## Start the services

On this Mac, start the project's Docker engine. With Docker Desktop, start Docker Desktop instead and use its Docker context.

```sh
colima start --profile madrasa
docker context use colima-madrasa
```

Start Supabase. For a clean review, reset the local database to the fictional fixtures. Resetting replaces local lessons, marks, messages and account changes. It also makes the fixture dates relative to today.

```sh
supabase start --exclude studio,imgproxy,logflare,vector,storage-api,supavisor,mailpit,postgres-meta
scripts/reset_seed.sh
```

Start the local call server and edge functions in a separate terminal. Keep it running through the call and wrap-up.

```sh
scripts/serve_calls_local.sh
```

## Open the clients

The iOS launcher boots the existing simulator named **Madrasa Family QA**. On a new Mac, install an iOS Simulator runtime in Xcode, then list the available devices. If the named simulator is missing, create it once. The example uses the device type and runtime on the review Mac. Choose an installed compatible pair from the lists if your Xcode version differs.

```sh
xcrun simctl list devices available
xcrun simctl list devicetypes
xcrun simctl list runtimes
# Only if Madrasa Family QA is missing
xcrun simctl create "Madrasa Family QA" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro com.apple.CoreSimulator.SimRuntime.iOS-26-2
```

Use a separate terminal for each launcher and leave it running during the review.

| Target | Command | Open |
|---|---|---|
| Web | `scripts/ui_review.sh web` | [Local Flutter app](http://localhost:5180) |
| iOS | `scripts/ui_review.sh ios` | iPhone Simulator |
| macOS | `scripts/ui_review.sh macos` | Native Mac window |

Each launcher reads the running local stack and supplies its connection settings to Flutter automatically. Each target opens with **Teacher**, **Student** and **Parent** cards. Tap one to sign in immediately as Ustadha Amina, Ahmed or his parent Samira. Amina also teaches Maryam (hifz) and Zayd (reading). For a browser-only rehearsal, open the local URL in three tabs and pick a different role in each. Reloading a local review tab returns to the chooser. The fictional identities come from the [seed file](../supabase/seed.sql).

## Find the screens

The app routes are `/signin`, `/` (the signed-in home), and `/invite/:code` (family onboarding). The lesson, reader, pupil record and register open inside the app. Use the controls below to reach their actual states.

| View | Tap path and what to look for |
|---|---|
| Teacher home and wide layout | Sign in as Amina. **Today** shows pupils, lesson actions and **Needs you**. Make the Mac or browser window at least 840 logical pixels wide to see the sidebar. Below that width, **Today**, **Students** and **Updates** move to the bottom bar. |
| Students and pupil record | **Students → Ahmed** opens his reading record, recent lesson, practice and history. On a wide window the record appears beside the list. On a phone it opens a separate screen. Select **Maryam → Hifz** for her memorisation work. |
| Register | On a wide window select **Register** in the sidebar. On a narrow window use **Today → Register**. Today's seeded entries include Ahmed's late arrival and Maryam's absence. |
| Teacher updates | **Updates → Drafts** groups pending messages by pupil. Select a pupil to read their timeline. Open a lesson draft, check the parent recipient and write feedback. Save it, reopen to verify the teacher’s wording, then approve and send. Check the parent’s Updates screen for the message. **Updates → Sent** shows approved messages. |
| Pupil home and reader | Open Ahmed's account. **Read** opens his assigned passage. Tap **Recap** to practise the complete printed lines containing his marked words. Choose **Quran** in the pupil navigation to open the standalone reader. Switch to **Profile** for progress, lesson history and pupil settings. The navigation sits at the bottom on a phone and at the side on a wide screen. Return to **Home** for homework. Scroll vertically through printed pages. Tap the page to reveal the controls. The layers button switches between Madani and the 610-page DigitalKhatt IndoPak edition. Pinch or use the magnifier to zoom. **English** opens verse translations. |
| Parent home and updates | Open Samira's account. **Last six lessons** shows Ahmed's attendance. **Latest update → Full / Simple** switches between versions of his approved message. Pull down to refresh after a teacher approves another update. |

## Walk through one lesson

1. Keep Ahmed signed in on Home, Quran or Profile. On Amina's screen open **Students → Ahmed → Call**. Starting the call rings Ahmed. **In person** opens a different lesson that has no media.
2. On the pupil screen, **Your teacher is calling → Answer** opens the shared page. An already joined lesson offers **Rejoin lesson**. Amina can tap a printed word and choose **Tajweed** to mark it. Check the same word on Ahmed's page.
3. On the parent home, tap **Listen** during the online lesson. Samira can hear the lesson and see the teacher's video when available. Only the teacher can publish video. The pupil uses audio and the parent listens silently.
4. On Amina’s screen, tap **Finish** to open the centred lesson summary. Grade any tasks that need an outcome. For a ranged assignment, select the first and last words on the Quran page or drag across the passage. Try giving a written practice instruction on its own, then finish the lesson. Keep the pupil in the room for this step.
5. Ahmed's **Finished** screen shows the next task and words marked during this lesson. Tap **Done** to return home. On Amina's screen, return to **Updates → Drafts** to review the new parent update.

## Review limits

- Ahmed's seeded appointment shows as **Next lesson · Today** with its time on his home, Samira's home and Amina's **Today**. It is set 15 minutes before the seed reset, so it still counts as today's lesson until a call links to it. Amina's next eligible online call that day links to it, after which it no longer shows. The workspace has no scheduling controls, so other pupils show **No lesson times set** or **No lesson scheduled**.
- Aaliyah’s parent invitation is pending in the seed. Her record stays hidden from the teacher until the family accepts.
- The printed pages and English verse translation work from the bundled edition. The word-meaning popup needs the Quran Foundation service. Without its server credentials or a connection, it shows the unavailable state.
- The local call server advertises Mac loopback. Use the Mac, its browser and its iOS simulator together. Physical phones need a reachable call service. Use the Mac or browser teacher client to check camera capture. Pupil and parent views require no camera permission.
- English parent updates can be reviewed and approved directly. Urdu and Arabic require a fluent teacher to edit both versions and confirm their wording before approval.

To replay from the original data, end the active lesson, close the review clients, run `scripts/reset_seed.sh` and reopen the clients. For the broader device and media test record, see the [verification report](verification.md).

## Try parent signup and enrolment

To run alongside another review build, use `MADRASA_REVIEW_PORT=5182 scripts/ui_review.sh web` and open http://localhost:5182. Apply pending local migrations with `supabase migration up --local` before starting. A fresh seed includes Al-Noor Madrasa, Ustadh Bilal and an unenrolled sibling named Safa. For an existing local demo, run `scripts/seed_marketplace_demo.sh` after the migrations to add the fixtures without a reset.

1. In the Teacher tab, use **Students → Invite a family** and enter a fictional name, track and the guardian email for the Parent role card from the seed. Copy the family invitation link. Open it in another tab and select **Parent**.
2. Change a field and tap **Save progress**. Close the tab and reopen the link, or sign in as the same guardian and choose **Options → Accept invitation** to resume. Check the details, give consent and tap **Complete signup**. Reopen the same link to see the receipt.
3. From **Parent → Marketplace**, pick Ahmed to browse the two published profiles. Open Ustadh Bilal, read the lesson details and tap **Watch teaching sample**. Switch the pupil to Safa to request a place. At Al-Noor Madrasa you can select a named programme with its own price. Ahmed’s existing class stays available for the call demo.
4. From **Student → Marketplace**, Ahmed can browse the same prices, profiles, samples and reviews. The parent controls applications. A current enrolment or pending departure prevents another application for the same pupil while allowing browsing.
5. Use **Teacher → More tools → Joining requests** to review requests to Al-Noor Madrasa, assign a teacher and accept or decline. The parent sees the result by reopening the marketplace.
6. To show editing on the same local web build, open `/?provider=individual` and tap **Teacher → More tools → Marketplace profile**. For the madrasa use `/?provider=madrasa` and tap **Teacher → Marketplace profile**. Each opens the seeded provider’s own workspace. Use the plain URL for the usual classroom teacher. These shortcuts require a loopback debug review build.
7. For an enrolled pupil, **Enrolment → Request to leave** starts departure. **Stop lessons now** ends teaching access immediately. A teacher can confirm under **More tools → Departure requests**, or support can confirm through its trusted service. Confirmation makes the pupil eligible to join elsewhere.

### Checking passage selection

On a Mac, drag across two or more words on the same printed page. On a touch screen, hold the first word, then drag. During a teacher's lesson the nearby menu offers marking and setting the reading range above the English option. Choose a mark and reopen the lesson from a family account to check that each selected word was saved. Tap outside or scroll to dismiss the menu. In personal reading, tap a word for its meaning where the translation source provides one.

A pupil or consenting parent can save a reading edition for that pupil. Open the reader again to check the preference, then start a new lesson. Each participant sees the edition saved with that lesson. Existing lessons keep their original page numbering.

In the reader, open the edition button and choose **Flowing text** to wrap the original words to the available width. Use the size controls for intermediate zoom levels. The right page arrow advances and the left arrow returns. A passage selection offers **Full verses** and **Word by word**. Full verses show the published translations of the verses containing the selection. Word by word shows available glosses for the selected words. The letters action exposes individual source characters, including vowel marks.

**Taallam beige** is the default. You can change it under **Appearance** in teacher settings or family profile options. **Original · system colours** follows the device's existing light or dark appearance. The choice is saved on that device.

### One-tap role buttons at the demo table

On localhost, each of the three launcher commands above opens **Teacher**, **Student** and **Parent** immediately, including the Mac teaching entry point and iOS family entry point. Each button opens the corresponding fictional account. Use **Sign out** in the current profile/settings to return to the chooser. The pupil path is **Profile → Settings → Sign out**.

For physical devices using the hosted demo, run the appropriate build command from `app/`. Set `MADRASA_DEMO_CLIENT_ENV` to the private operator copy of the hosted stack’s generated `client.env`, containing the endpoint and public client key. Each platform needs the invitation flag, including Android.

| Target | Hosted demo build |
|---|---|
| Mac | `flutter build macos --release -t lib/main_teacher.dart --dart-define-from-file="$MADRASA_DEMO_CLIENT_ENV" --dart-define=DEMO_INVITATION=true` |
| iPhone | `flutter build ios --release -t lib/main_family.dart --dart-define-from-file="$MADRASA_DEMO_CLIENT_ENV" --dart-define=DEMO_INVITATION=true` |
| Pixel | `flutter build apk --release -t lib/main_family.dart --dart-define-from-file="$MADRASA_DEMO_CLIENT_ENV" --dart-define=DEMO_INVITATION=true` |

Enter the existing event invitation once on each fresh native installation before handing it to a reviewer. The app remembers the signed invitation on that device for its remaining lifetime, currently eight hours. Within that window relaunching opens the role buttons directly. Switching roles fetches a fresh session from the gated server. The public website retains its own invitation gate.

## Rehearse a teacher transfer

Load the optional fictional Teacher 2 fixture into the running **local** database after the regular seed.

```sh
docker exec -i supabase_db_madrasa-platform psql -X -1 -v ON_ERROR_STOP=1 \
  -U postgres -d postgres < supabase/transfer_showcase.sql
MADRASA_TRANSFER_SHOWCASE=1 MADRASA_REVIEW_PORT=5191 scripts/ui_review.sh web
```

Open http://localhost:5191 in separate tabs for Parent, Teacher and Teacher 2. Parent starts on Ahmed’s home. Open **Options → Enrolment** and request to leave. Amina opens **More tools → Departure requests** and confirms. As Parent, open **Marketplace → Teacher 2**, select **Reading and tajweed** and request a place for Ahmed. As Teacher 2, open **More tools → Joining requests**, accept and assign Teacher 2. Then open **Students → Ahmed**.

Open the **Next task** card to see the passage. Each dated correction opens the Quran on the saved word. The original notes and lesson history remain further down the pupil record. Teacher 2 can see shared learning notes after assignment, while a teacher’s private wrap-up notes remain restricted to their author. The rehearsal changes Ahmed’s local enrolment. Reset the disposable local seed and reapply the fixture to repeat it.

## Rehearse the annotated Quran record

Load the optional fictional reading examples after seeding the local demo.

```sh
docker exec -i supabase_db_madrasa-platform psql -X -1 -v ON_ERROR_STOP=1 \
  -U postgres -d postgres < supabase/reading_record_showcase.sql
```

As Ahmed’s parent, open **Progress → Marks on the Quran**. Scroll through pages, use the marked-pages button to jump to an earlier correction, or use **Save Quran reading record** to create an offline HTML file. The file contains the recorded lesson ranges, licensed Indo-Pak text, highlighted words and their visible correction notes. On Mac use a two-finger vertical scroll, Page Up and Page Down, or the page arrows. As Ahmed, use the **Quran** tab’s searchable surah picker and page list to jump anywhere in the installed edition.

## Start the password-free showcase

With the local Supabase demo running, use `scripts/showcase.sh` to build and open the local account chooser on the Mac. Use `scripts/showcase.sh pixel` to also open the same demo on a USB-connected Pixel. Leave the terminal running. Choose **Teacher**, **Student** or **Parent**. The fictional parent stays unlocked when the preview is backgrounded. For live calls, keep the local services from **Start the services** running. The local iPhone Simulator launch remains `scripts/ui_review.sh ios`.
