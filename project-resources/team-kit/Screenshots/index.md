# Madrasa Platform demo screenshot kit

Captured 28 November 2026 from local demo builds using fictional seed records. The kit contains original captures in `native/` and, for the iPhone flows, simulator screenshots presented inside Apple's matching iPhone frame in `framed/`.

## Screens

| File | View | Capture source |
|---|---|---|
| `teacher-home.png` | Teacher overview | Isolated macOS Madrasa Review app |
| `teacher-roster.png` | Student roster | Isolated macOS Madrasa Review app |
| `teacher-register.png` | Attendance register | Isolated macOS Madrasa Review app |
| `teacher-approved-update.png` | Approved parent update | Isolated macOS Madrasa Review app |
| `teacher-pupil-profile.png` | Student learning record | Isolated macOS Madrasa Review app |
| `teacher-word-picker.png` | In-person lesson word picker | Isolated macOS Madrasa Review app |
| `teacher-in-person-mark.png` | In-person recitation with word marks | Isolated macOS Madrasa Review app |
| `teacher-wrap-up.png` | Lesson summary and next-task form | Isolated macOS Madrasa Review app |
| `student-home.png` | Student home and today's task | iOS Simulator, current local build |
| `student-quran-homework.png` | Quran homework with marked words | iOS Simulator, current local build |
| `student-recap.png` | Whole-line practice around marked words | iOS Simulator, current local build |
| `student-progress.png` | Practice progress | iOS Simulator, current local build |
| `student-profile.png` | Student profile | iOS Simulator, current local build |
| `parent-home.png` | Parent dashboard and update | iOS Simulator, current local build |
| `parent-simple-update.png` | Parent dashboard in Simple mode | iOS Simulator, current local build |

## Capture details

- Teacher images came from the isolated `Madrasa Review` app (`uk.synthetiq.madrasa.roleProof`) with local demo data; the gallery shows a fictional in-person lesson.
- Student and parent images are direct screenshots from dedicated iOS QA simulators running the current local build. Their model identifier is `iPhone18,3` (iPhone 17), running iOS 26.2. Original simulator captures are in `native/`.
- The framed iPhone images use Apple's supplied DeviceKit `phone11.devicechrome` composite mapped to `iPhone18,3` in `chrome_map.plist`. The device frame is Apple's original asset; only the simulator screen content is placed into its screen opening. See matching files in `framed/`.
- All people and family details shown are fictional demo records. No contact details are included. Quran page content is rendered by the app from its licensed assets.
- These are workflow demo captures, not a complete App Store listing or a claim of production service readiness.
