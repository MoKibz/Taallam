# Madrasa hosted acceptance, 28 November 2026

- Three new Chrome contexts redeemed the public invitation and signed into the deployed Flutter app as the fictional teacher, pupil and parent. Default Chrome networking verified the Cloudflare invitation and the live mark flow.
- In the media check the browser connected to the TLS-verified origin during DNS propagation. The Flutter teacher selected Call student, the pupil selected Answer and the parent selected Listen in. Chrome simulated media devices. The three peers supplied these nonzero RTP packet counts in independent snapshots.
- Teacher sent audio (42) and video (53, 14 and 85 across simulcast encodings), and received pupil audio (36). Device requests were microphone and camera.
- Pupil sent audio (43) and received teacher audio (41) and teacher video (11). The only device request was for the microphone.
- Parent received two audio streams (35 and 37) and video (9), with zero outbound streams and no device requests.
- In a separate public-path live lesson, the teacher explicitly selected Ahmed, then marked 1:1:2 as Pronunciation. The pupil’s screenshot crop at that word went from 0 to 99 red pixels. The pupil’s authenticated backend query returned the same word ID and type for that lesson.
- Sessions created during these browser checks were ended as the teacher; a subsequent read verified ended_at. No external messages were sent or approved. Real camera, microphone, network handover and physical devices were outside this verification.
- Final Android artifact tested at the time was Madrasa Family.apk, sha256 221073d4ffaa027c6c200937651ed42afeb598578159389e2815eba2cb18fc61. A new Android 15 ARM64 Pixel 6 emulator installed the APK, redeemed the invitation, signed in with the rotated demo credentials and displayed Ahmed’s assigned range 1:1:1 – 1:7:3. APK target API 36, minimum API 24, microphone permission present and camera permission and camera features absent. No native call was exercised in this release check. The disposable emulator was deleted after verification. Any later rebuilt APK has a separate identity.

## Guardian controls

- The subsequent Android release, SHA-256 8ba801f3dbab9a27087d110e8a8ec0d699ce1f9a8f5a523258035406249b96a6, passed in a fresh Android 15 ARM64 emulator. Ahmed’s fictional parent redeemed the invitation, signed in, opened Manage teachers, viewed the stop-lessons confirmation for Amina and tapped Cancel. The dialog closed and Amina remained selected as Ahmed’s current teacher. The emulator was removed afterwards.
- A fresh Chrome context on the public Family site passed invitation redemption, parent sign-in and Ahmed’s Manage teachers screen. The confirmation explained the lesson ending, teacher access loss and retention of family progress. Cancel dismissed it. The parent’s authenticated contact query returned the same assignment IDs and teachers before and after, and the browser sent zero stop-assignment requests. The independent checkout for this check was clean at 3c5f501.

## Final public-route call

- With the updated room lifecycle deployed and rotated demo credentials, all three fresh Chrome contexts passed the public Cloudflare invitation and Flutter sign-in. The teacher selected Ahmed and called, the pupil answered and the parent joined silently. Chrome supplied simulated media input.
- Teacher sent 12 audio packets and 6/35/26 video packets across simulcast streams, and received 11 pupil audio packets. Pupil requested only a microphone, sent 12 audio packets and received 10 audio and 2 video packets. Parent requested no device, sent no media, and received 11 and 10 audio packets from separate streams plus 4 video packets.
- The teacher ended the test session. A follow-up authenticated read verified its ended_at timestamp. All browser contexts closed. No parent approval or message was sent.

## Offline-entry and graceful-close release

- The Android APK of 277,712,912 bytes, SHA-256 2990ba0758b2f1342182e5038270c959b3b2d0bf279cf573e4a415d97c5f8abd, was installed on a fresh Android 15 emulator with airplane mode enabled, Wi-Fi disabled and no IP route. Before unlocking the invitation, Open Quran displayed page 1 and a tap on 1:1:1 opened the expected word dialog.
- After networking was restored, the first invitation attempt showed the retry message. Re-entering the code in the same running app succeeded. The check did not distinguish transient reconnection from input timing. Ahmed’s ordinary pupil login then displayed the assigned range 1:1:1 – 1:7:3. Original emulator network settings were restored and the disposable emulator deleted.
- On the matching final deployed web app, the teacher signed in, selected Ahmed and created a session using Call student. The pupil signed in and answered. Teacher sent 69 audio packets and 59/25/13 video packets across encodings and received 60 pupil audio packets. Pupil sent 75 audio packets and received 77 teacher audio and 5 video packets, requesting only the microphone. The teacher-authenticated end-session endpoint closed the lesson with the seeded tasks unchanged. Both Flutter clients returned to their normal homes, and the persisted ended_at timestamp was verified.
