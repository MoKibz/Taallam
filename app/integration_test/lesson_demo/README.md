# Native simulator lesson demo

Use a dedicated iOS simulator, the local seeded Supabase stack and the local LiveKit server. The test signs in as the fictional Ahmed, Maryam, Amina and Ahmed’s parent. Reserve Ahmed’s and Maryam’s online lessons during a run. The test leaves completed lessons, register corrections, open homework and an explicitly approved English update. Run the local seed reset after all concurrent QA has finished.

Set the shell variable `demo_simulator` to the dedicated, booted simulator’s UDID in both terminals. Install Chrome and the two Node test packages into a temporary directory. Start the synthetic teacher on loopback port 54332 from the project root.

```sh
demo_deps=$(mktemp -d)
npm install --prefix "$demo_deps" playwright@1.65.1 livekit-client@2.25.0
MADRASA_SIMULATOR_ID="$demo_simulator" node app/integration_test/lesson_demo/teacher_media.cjs "$demo_deps"
```

In the second terminal, install the app and deny microphone access before each run. Flutter removes the app after an integration test, so repeat the install and permission steps for each rehearsal. The student app uses a test hook to suppress capture, joins the real room and receives the synthetic teacher’s canvas video. This simulator fixture publishes no audio. The parent connects with its own server-issued token and publishes zero tracks. Hardware capture and human speech are outside this test.

```sh
cd app
flutter build ios --simulator --debug -t lib/main_family.dart --dart-define-from-file=.env
xcrun simctl install "$demo_simulator" build/ios/iphonesimulator/Runner.app
xcrun simctl privacy "$demo_simulator" revoke microphone uk.synthetiq.madrasa.madrasaPlatform
flutter test integration_test/lesson_demo_test.dart -d "$demo_simulator" --dart-define-from-file=.env --dart-define=MADRASA_DEMO_SIMULATOR=true --reporter expanded
```

The timer starts before the teacher sends the mark and stops after a native Flutter frame contains the red decoration over the selected word on screen. This measures a simulator frame, excluding physical panel and camera latency. The first call arrives while the student’s Realtime socket is deliberately disconnected, exercising the foreground recovery check. The test also exercises reconnection by leaving and reopening the lesson, compares the pupils’ practice screens and verifies the parent only reads the approved English message. For a silent backup, use `xcrun simctl io "$demo_simulator" recordVideo --codec=h264 <output.mov>` and stop the recording with SIGINT.

## Persistent teacher call on Flutter Web

Use the same seeded local stack and temporary Playwright installation. Reserve Amina and Ahmed during the rehearsal. Run `flutter build web --no-wasm-dry-run --dart-define-from-file=.env --target lib/main_demo.dart` from `app`, and serve `build/web` over loopback HTTP. From the project root, pass the dependency directory, local web URL and local app configuration to the test.

```sh
node app/integration_test/lesson_demo/teacher_workspace_call.cjs "$demo_deps" http://127.0.0.1:57333 app/.env
```

The teacher and pupil use two real Flutter web clients in separate Chrome contexts with synthetic media permissions. The test verifies the original WebRTC publisher stays connected while the teacher opens Updates, mutes the microphone in the bubble and restores the call from another pupil. It also checks keyboard marking and page turns, the camera control, persisted marks and the pupil’s Finished screen.
