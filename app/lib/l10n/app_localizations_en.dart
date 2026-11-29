// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceOriginal => 'Original · system colours';

  @override
  String get appearanceBeige => 'Taallam beige';

  @override
  String get callLeaveQuestion => 'Leave this lesson?';

  @override
  String get callLeaveNow => 'Leave the call now?';

  @override
  String get callLeaveDetail => 'The lesson stays open. You can rejoin while it is running.';

  @override
  String get callStay => 'Stay in lesson';

  @override
  String get callContinue => 'Continue';

  @override
  String get callEndEveryone => 'End the lesson for everyone?';

  @override
  String get callEndDetail => 'This closes the call and saves your wrap-up.';

  @override
  String get leaveTitle => 'Enrolment';

  @override
  String get leaveQueue => 'Departure requests';

  @override
  String get leaveNoRequests => 'No departures awaiting confirmation.';

  @override
  String get leaveNone => 'No open enrolment for this pupil.';

  @override
  String get leaveActive => 'Currently enrolled';

  @override
  String get leaveRequest => 'Request to leave';

  @override
  String get leaveRequestDetail => 'Ask to end this enrolment. Lessons may continue until the departure is confirmed. Your child keeps their learning record.';

  @override
  String get leavePending => 'Awaiting departure confirmation';

  @override
  String get leavePendingDetail => 'The teacher or authorised support must confirm before this pupil can browse other madrasas.';

  @override
  String get leaveClosed => 'Departure confirmed';

  @override
  String get leaveClosedDetail => 'Your child keeps their learning record. Use Find a madrasa to look for a new place.';

  @override
  String get leaveStop => 'Stop lessons now';

  @override
  String get leaveStopDetail => 'End live lessons now and remove teaching access to this pupil’s record. The family keeps access. The enrolment stays open until departure is requested and confirmed.';

  @override
  String get leaveStopped => 'Lessons stopped. Teaching access has ended.';

  @override
  String get leaveHelp => 'For help, share this enrolment reference with your madrasa or your usual platform support contact.';

  @override
  String get leaveReference => 'Enrolment reference';

  @override
  String get leaveConfirm => 'Confirm departure';

  @override
  String get leaveConfirmDetail => 'Close this enrolment and end any remaining lessons and teaching access. The family keeps the pupil’s record and can look for a new place.';

  @override
  String get demoChooseAccount => 'Choose a demo account';

  @override
  String get demoRoleError => 'Couldn’t open this account. Tap to try again.';

  @override
  String get title => 'Madrasa';

  @override
  String get family => 'Family';

  @override
  String get teacher => 'Teacher';

  @override
  String get student => 'Student';

  @override
  String get parent => 'Parent';

  @override
  String get admin => 'Organiser';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get signInFailed => 'Sign-in failed. Check your details and try again.';

  @override
  String get wrongApp => 'Open the other Madrasa app to use this account.';

  @override
  String get missingConfig => 'Set the Supabase connection in the app environment and rebuild.';

  @override
  String get pupils => 'My pupils';

  @override
  String get children => 'My children';

  @override
  String get today => 'Today’s task';

  @override
  String get record => 'Learning record';

  @override
  String get retry => 'Try again';

  @override
  String get unavailable => 'Couldn’t load this record.';

  @override
  String get empty => 'No pupils yet';

  @override
  String get noTask => 'No task set yet';

  @override
  String get reading => 'Reading';

  @override
  String get hifz => 'Hifz';

  @override
  String get both => 'Reading and hifz';

  @override
  String get sabak => 'New memorisation';

  @override
  String get sabqi => 'Recent revision';

  @override
  String get manzil => 'Older revision';

  @override
  String get done => 'Done';

  @override
  String get needsRepeat => 'Needs repeat';

  @override
  String get readThis => 'I’ve read this';

  @override
  String get workspace => 'Teaching workspace';

  @override
  String get fullName => 'Name';

  @override
  String get range => 'Assigned range';

  @override
  String get history => 'Lesson history';

  @override
  String get noHistory => 'No lessons yet';

  @override
  String get back => 'Back';

  @override
  String get lessonCall => 'Call';

  @override
  String get lessonInPerson => 'In person';

  @override
  String get lessonOnlineTitle => 'Live lesson';

  @override
  String get lessonInPersonTitle => 'In-person lesson';

  @override
  String get lessonIncoming => 'Your teacher is calling';

  @override
  String get lessonActive => 'Lesson in progress';

  @override
  String get lessonAnswer => 'Answer';

  @override
  String get lessonRejoin => 'Rejoin lesson';

  @override
  String get lessonListen => 'Listen';

  @override
  String get lessonRange => 'Set reading range';

  @override
  String get lessonTapStart => 'Tap the first word';

  @override
  String get lessonTapEnd => 'Tap the last word';

  @override
  String get lessonWrongOrder => 'Choose an end word after the start word.';

  @override
  String get lessonMistake => 'Mark a mistake';

  @override
  String get lessonTajweed => 'Tajweed';

  @override
  String get lessonPronunciation => 'Pronunciation';

  @override
  String get lessonForgot => 'Needed a prompt';

  @override
  String get lessonWrongWord => 'Wrong or skipped word';

  @override
  String get lessonStop => 'Stopping or starting';

  @override
  String get lessonNote => 'Optional note';

  @override
  String get lessonSaveMark => 'Mark';

  @override
  String get lessonWrap => 'Finish';

  @override
  String get lessonFinish => 'Finish';

  @override
  String get lessonHide => 'Hide text on student’s screen';

  @override
  String get lessonTextHidden => 'Recite from memory';

  @override
  String get lessonNext => 'Next task';

  @override
  String get lessonFirst => 'First word ID';

  @override
  String get lessonLast => 'Last word ID';

  @override
  String get lessonDue => 'Due date';

  @override
  String get lessonDate => 'Choose date';

  @override
  String get lessonGrade => 'Grade each task';

  @override
  String get lessonGradeRequired => 'Choose a grade for each task.';

  @override
  String get lessonInvalidWords => 'Choose two valid words in reading order.';

  @override
  String get lessonUnavailable => 'Couldn’t save this change. Try again.';

  @override
  String get lessonMediaError => 'Call media is unavailable. Check device permissions and try again.';

  @override
  String get lessonConnecting => 'Connecting the call…';

  @override
  String get lessonConnected => 'Call connected';

  @override
  String get lessonParentHere => 'Parent listening';

  @override
  String lessonPage(int page) {
    return 'Page $page';
  }

  @override
  String get lessonPrevPage => 'Previous page';

  @override
  String get lessonNextPage => 'Next page';

  @override
  String get lessonWaiting => 'Waiting for the student';

  @override
  String get lessonJoinError => 'Couldn’t open the lesson.';

  @override
  String get lessonTaskKind => 'Task type';

  @override
  String get lessonEnded => 'Lesson ended';

  @override
  String get lessonCancel => 'Cancel';

  @override
  String get lessonPickTrack => 'Choose the lesson track';

  @override
  String get practice => 'Practice';

  @override
  String get repeatedWords => 'Repeated words';

  @override
  String get lastLessonWords => 'Words from the last lesson';

  @override
  String get repeatedTypes => 'Recurring mistakes';

  @override
  String get markHistory => 'Marks on the Quran';

  @override
  String get profileNotes => 'Teacher notes';

  @override
  String get knowledge => 'What I know';

  @override
  String get know => 'Know';

  @override
  String get dontKnow => 'Still learning';

  @override
  String get strength => 'Strength';

  @override
  String get weakness => 'Needs work';

  @override
  String get general => 'General';

  @override
  String get tajweed => 'Tajweed';

  @override
  String get pronunciation => 'Pronunciation';

  @override
  String get forgot => 'Needed prompting';

  @override
  String get wrongWord => 'Wrong word';

  @override
  String get stopMistake => 'Stopping or starting';

  @override
  String get register => 'Register';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get present => 'Present';

  @override
  String get absent => 'Absent';

  @override
  String get late => 'Late';

  @override
  String get unknownAttendance => 'Awaiting attendance';

  @override
  String get noLessonsOnDate => 'No lessons on this date';

  @override
  String get correctionLog => 'Attendance changes';

  @override
  String get noChanges => 'No changes yet';

  @override
  String get needsHelp => 'Needs help';

  @override
  String get noHelpFlags => 'No pupils flagged';

  @override
  String get missedLesson => 'Missed a lesson';

  @override
  String get repeatTasks => 'Two tasks need repeating';

  @override
  String get startCall => 'Call student';

  @override
  String get startInPerson => 'Start in-person lesson';

  @override
  String get profileDetails => 'Profile';

  @override
  String get changeTeacher => 'Change teacher';

  @override
  String get teacherCode => 'Individual teacher ID';

  @override
  String get noOtherTeachers => 'No other teachers available';

  @override
  String wordInLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count lessons',
      one: 'In 1 lesson',
    );
    return '$_temp0';
  }

  @override
  String typeCount(String type, int count, int total) {
    return '$type · $count of $total marks';
  }

  @override
  String pageNumber(int number) {
    return 'Page $number';
  }

  @override
  String minutesCount(int count) {
    return '$count min';
  }

  @override
  String dueBy(String date) {
    return 'Due $date';
  }

  @override
  String readOn(String date) {
    return 'Read $date';
  }

  @override
  String markCount(int count) {
    return '$count marks';
  }

  @override
  String get inPerson => 'In person';

  @override
  String get onlineLesson => 'Online';

  @override
  String get noMarks => 'No marks';

  @override
  String get noNotes => 'No notes yet';

  @override
  String get noKnowledge => 'No items yet';

  @override
  String get noPractice => 'No words to revisit';

  @override
  String get currentTeachers => 'Teacher';

  @override
  String get currentParents => 'Parent';

  @override
  String get madani15 => 'Madani · 15 lines';

  @override
  String get indopak15 => 'IndoPak · 15 lines';

  @override
  String get indopak13 => 'IndoPak · 13 lines';

  @override
  String get pendingTask => 'To do';

  @override
  String get saveItem => 'Save';

  @override
  String get addNote => 'Add note';

  @override
  String get addKnowItem => 'Add learning item';

  @override
  String get itemLabel => 'Learning item';

  @override
  String get notesOrItems => 'Notes and learning items';

  @override
  String get taskHistory => 'Previous tasks';

  @override
  String get quranReader => 'Quran reader';

  @override
  String get quranEnglishTranslation => 'English verse translation';

  @override
  String get quranChooseSurah => 'Choose a surah';

  @override
  String get quranPreviousPage => 'Previous page';

  @override
  String get quranNextPage => 'Next page';

  @override
  String quranPageLabel(int page) {
    return 'Page $page';
  }

  @override
  String quranVerseLabel(String reference) {
    return 'Verse $reference';
  }

  @override
  String get quranMeaningUnavailable => 'An English meaning for this word is unavailable in this edition.';

  @override
  String get quranPageUnavailable => 'This page is outside the installed selection.';

  @override
  String get quranLayoutUnavailable => 'This layout is unavailable in the installed edition.';

  @override
  String get quranClose => 'Close';

  @override
  String get quranTextHidden => 'Text hidden';

  @override
  String get quranTranslationCredit => 'Translation by Talal Itani, ClearQuran.com';

  @override
  String get quranZoomIn => 'Enlarge page';

  @override
  String get quranZoomOut => 'Fit page';

  @override
  String quranWordLabel(String word, String reference) {
    return '$word, $reference';
  }

  @override
  String get quranJump => 'Go to surah';

  @override
  String get createAccount => 'Create account';

  @override
  String get confirmEmail => 'Check your email, then sign in.';

  @override
  String get deviceCode => 'Child’s sign-in code';

  @override
  String get useDeviceCode => 'Use a child’s code';

  @override
  String get createMadrasa => 'Register a madrasa';

  @override
  String get individualTeacher => 'Teach independently';

  @override
  String get acceptInvite => 'Accept invitation';

  @override
  String get orgName => 'Madrasa or teaching name';

  @override
  String get country => 'Country code';

  @override
  String get consentBody => 'Your child uses audio only. Only the teacher is on camera. You can watch and listen silently, see every mark and note, and stop lessons at any time. This pilot does not record lessons. Any future recording will expire after 48 hours.';

  @override
  String get consentAccept => 'I am the guardian and agree to these lesson arrangements.';

  @override
  String get inviteCode => 'Invitation code';

  @override
  String get language => 'Preferred language';

  @override
  String get continueAction => 'Continue';

  @override
  String get invitePupil => 'Invite a family';

  @override
  String get inviteStaff => 'Invite a teacher';

  @override
  String get guardianEmail => 'Parent’s email';

  @override
  String get selectTeacher => 'Assigned teacher';

  @override
  String get track => 'Track';

  @override
  String get copy => 'Copy';

  @override
  String get close => 'Close';

  @override
  String get inviteInstructions => 'Share this private link with the person you invited. Ask them to open it and sign in with the email address you entered.';

  @override
  String get deviceInstructions => 'Enter this code on the child’s sign-in screen within ten minutes.';

  @override
  String get failedAction => 'Couldn’t complete this action. Check the details and try again.';

  @override
  String get reader => 'Quran reader';

  @override
  String get tools => 'Teaching tools';

  @override
  String get unlockFamily => 'Unlock parent view';

  @override
  String get refresh => 'Refresh';

  @override
  String get lessonTab => 'Lesson';

  @override
  String get progressTab => 'Progress';

  @override
  String get memorised => 'Memorised so far';

  @override
  String get noMemorised => 'Completed new portions will appear here.';

  @override
  String get familyLatest => 'Latest update';

  @override
  String get familyNoSent => 'No lesson updates yet.';

  @override
  String get familyReviewTitle => 'Review parent update';

  @override
  String get familyDrafts => 'Updates to review';

  @override
  String get familyNoDrafts => 'No updates awaiting review.';

  @override
  String get familySent => 'Update sent';

  @override
  String get familyFull => 'Full message';

  @override
  String get familySimple => 'Simple version';

  @override
  String get familyApprove => 'Approve';

  @override
  String get familyVoice => 'Read aloud';

  @override
  String get familyStop => 'Stop reading';

  @override
  String get familyVoiceUnavailable => 'A voice for this language is unavailable on this device.';

  @override
  String familyFallback(String language) {
    return 'The family prefers $language. English is ready to review. A fluent speaker still needs to check the $language template.';
  }

  @override
  String get familyUnsupported => 'The family\'s preferred language has no template yet. Review the English version.';

  @override
  String get familyPreviewWarning => 'Preview only. A fluent teacher can write both versions in this language, then confirm the wording before sending.';

  @override
  String get familyConfirmWording => 'I am fluent in this language and have checked both versions.';

  @override
  String get familyEnglish => 'English';

  @override
  String get familyUrdu => 'Urdu';

  @override
  String get familyArabic => 'Arabic';

  @override
  String get familyAttendance => 'Last attendance';

  @override
  String get familyNoAttendance => 'No completed lessons yet';

  @override
  String get familyWeekly => 'Reading time this week';

  @override
  String familySeconds(int count) {
    return '$count s';
  }

  @override
  String familyHeading(String student) {
    return 'Lesson update for $student.';
  }

  @override
  String familyRange(String passage) {
    return 'Lesson passage: $passage.';
  }

  @override
  String familyMistakes(int count) {
    return 'Mistakes marked: $count.';
  }

  @override
  String familyCommon(String types) {
    return 'Most frequent: $types.';
  }

  @override
  String familyHomework(String task) {
    return 'Next task: $task.';
  }

  @override
  String familyWhen(String date) {
    return 'Due $date.';
  }

  @override
  String get familyAbsent => 'Attendance: absent.';

  @override
  String get familyLate => 'Attendance: late.';

  @override
  String get familyPresent => 'Attendance: present.';

  @override
  String familySimpleMarks(int count) {
    return 'Marked mistakes: $count.';
  }

  @override
  String familySimpleTask(String passage) {
    return 'Practise $passage.';
  }

  @override
  String familyVerse(String surah, String ayah) {
    return '$surah, ayah $ayah';
  }

  @override
  String familyVerses(String surah, String first, String last) {
    return '$surah, ayahs $first–$last';
  }

  @override
  String familyPassages(String first, String last) {
    return '$first to $last';
  }

  @override
  String familySurah(int number) {
    return 'Surah $number';
  }

  @override
  String get decline => 'Decline request';

  @override
  String get pupilName => 'Pupil’s name';

  @override
  String get requestPlace => 'Request a place';

  @override
  String get requestedPlace => 'Request sent';

  @override
  String get joinRequests => 'Joining requests';

  @override
  String get findMadrasa => 'Find a madrasa';

  @override
  String get noEntries => 'No entries yet';

  @override
  String get moveTeacher => 'Move to an invited teacher';

  @override
  String get replacingTeacher => 'Current teacher';

  @override
  String get confirmTransfer => 'I agree to end this assignment and share the existing learning record with the invited teacher.';

  @override
  String get joinFamily => 'Create a family account';

  @override
  String get readOnly => 'Open Quran';

  @override
  String get lessonHeardTasks => 'Grade the parts heard today. Leave the others open.';

  @override
  String get lessonExtraRevision => 'Also set revision';

  @override
  String get lessonNextTasks => 'Next tasks';

  @override
  String get demoInvitation => 'Enter your invitation to open the Madrasa demo.';

  @override
  String get demoInviteError => 'Could not open the demo. Check the invitation and your connection.';

  @override
  String get manageTeachers => 'Manage teachers';

  @override
  String get stopLessons => 'Stop lessons with this teacher';

  @override
  String get stopLessonsDetail => 'Any lesson with this teacher will end. They will lose access to your child’s record. Your family will keep all progress and can choose another teacher later.';

  @override
  String get shareWithTeacher => 'I agree to share this pupil’s existing learning record with the invited teacher.';

  @override
  String get twStudents => 'Students';

  @override
  String get twClasses => 'Classes';

  @override
  String get twCalls => 'Calls';

  @override
  String get twUpdates => 'Updates';

  @override
  String get twLater => 'Later';

  @override
  String get twNeeds => 'Needs you';

  @override
  String get twReady => 'Ready to teach';

  @override
  String get twUnscheduled => 'No lesson times set';

  @override
  String get twTrackGroups => 'By learning track';

  @override
  String get twSearch => 'Search students';

  @override
  String get twNoMatch => 'No matching students';

  @override
  String get twTasks => 'Open tasks';

  @override
  String get twLast => 'Last lesson';

  @override
  String get twDrafts => 'Drafts';

  @override
  String get twSent => 'Sent';

  @override
  String get twPastCalls => 'Recent calls';

  @override
  String get twMore => 'More';

  @override
  String get twClassRoster => 'Roster';

  @override
  String get twTodayCalls => 'Calls today';

  @override
  String get lessonNotNow => 'Not now';

  @override
  String get lessonMute => 'Mute';

  @override
  String get lessonUnmute => 'Unmute';

  @override
  String get lessonCamera => 'Camera';

  @override
  String get lessonCameraOff => 'Camera off';

  @override
  String get lessonLeave => 'Leave';

  @override
  String get lessonWorkspace => 'Workspace';

  @override
  String get lessonReturn => 'Back to lesson';

  @override
  String lessonHideFrom(String name) {
    return 'Hide from $name';
  }

  @override
  String lessonHiddenFrom(String name) {
    return 'Hidden from $name';
  }

  @override
  String lessonMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks',
      one: '1 mark',
      zero: 'No marks',
    );
    return '$_temp0';
  }

  @override
  String get lessonComingBack => 'Coming back';

  @override
  String get lessonRangeTitle => 'Range';

  @override
  String get lessonCallNow => 'In a lesson now';

  @override
  String get lessonReconnecting => 'Reconnecting…';

  @override
  String get lessonMarksTitle => 'Marks';

  @override
  String get lessonTools => 'Lesson tools';

  @override
  String get lessonAddNote => 'Add note';

  @override
  String get choosePicture => 'Choose picture';

  @override
  String get pictureCar => 'Car';

  @override
  String get pictureRocket => 'Rocket';

  @override
  String get pictureKite => 'Kite';

  @override
  String get pictureBoat => 'Boat';

  @override
  String get pictureBall => 'Ball';

  @override
  String get picturePlane => 'Plane';

  @override
  String get pictureBike => 'Bike';

  @override
  String get homeRead => 'Read';

  @override
  String get homeGoOver => 'Go over';

  @override
  String get homeNoLessonTime => 'No lesson scheduled';

  @override
  String get homeFinished => 'Finished';

  @override
  String get homeLastSix => 'Last six lessons';

  @override
  String get homeFull => 'Full';

  @override
  String get homeSimple => 'Simple';

  @override
  String get homeListen => 'Listen';

  @override
  String homeAyahs(String range) {
    return 'Ayah $range';
  }

  @override
  String homeAyahRange(String range) {
    return 'Ayahs $range';
  }

  @override
  String get homeReadAlready => 'Marked as read';

  @override
  String get homeOptions => 'Options';

  @override
  String get homeNextLesson => 'Next lesson';

  @override
  String get homeNoLessons => 'No lessons yet';

  @override
  String get twToday => 'Today';

  @override
  String get twTask => 'Task';

  @override
  String get twComingBack => 'Coming back';

  @override
  String get twToDo => 'To do';

  @override
  String get twUpNext => 'Up next';

  @override
  String rangeAcrossSurahs(String firstSurah, String firstAyah, String lastSurah, String lastAyah) {
    return '$firstSurah $firstAyah – $lastSurah $lastAyah';
  }

  @override
  String updateRead(String student, String passage, String when) {
    return '$student read $passage $when.';
  }

  @override
  String updateCame(String student, String when) {
    return '$student came to the lesson $when.';
  }

  @override
  String updateLateRead(String student, String when, String passage) {
    return '$student came late $when and read $passage.';
  }

  @override
  String updateLate(String student, String when) {
    return '$student came late to the lesson $when.';
  }

  @override
  String updateAbsent(String student, String when) {
    return '$student missed the lesson $when.';
  }

  @override
  String get updateToday => 'today';

  @override
  String updateOnDay(String day) {
    return 'on $day';
  }

  @override
  String get updateNoMistakes => 'No mistakes were marked.';

  @override
  String updateMistakes(int count, String focus) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mistakes to go over, mostly $focus.',
      one: 'One mistake to go over: $focus.',
    );
    return '$_temp0';
  }

  @override
  String updateFocus(String type) {
    String _temp0 = intl.Intl.selectLogic(
      type,
      {
        'tajweed': 'tajweed',
        'pronunciation': 'pronunciation',
        'forgot': 'remembering the words',
        'wrongWord': 'reading the right word',
        'stop': 'where to stop and start',
        'other': '$type',
      },
    );
    return '$_temp0';
  }

  @override
  String updateAnd(String first, String second) {
    return '$first and $second';
  }

  @override
  String updateNext(String kind, String passage) {
    return 'Next $kind: $passage.';
  }

  @override
  String updateNextBy(String kind, String passage, String day) {
    return 'Next $kind: $passage, by $day.';
  }

  @override
  String updateSimpleCame(String student) {
    return '$student came today.';
  }

  @override
  String updateSimpleCameOn(String student, String day) {
    return '$student came on $day.';
  }

  @override
  String updateSimpleLate(String student) {
    return '$student came late.';
  }

  @override
  String updateSimpleAbsent(String student) {
    return '$student missed the lesson.';
  }

  @override
  String updateSimpleRead(String passage) {
    return 'Read $passage.';
  }

  @override
  String updateSimpleMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mistakes to go over.',
      one: '1 mistake to go over.',
      zero: 'No mistakes.',
    );
    return '$_temp0';
  }

  @override
  String updateSimpleNext(String passage) {
    return 'Next: $passage.';
  }

  @override
  String updateSimpleBy(String day) {
    return 'By $day.';
  }

  @override
  String get shellAll => 'All';

  @override
  String get shellInviteHint => 'Invite a family to get started.';

  @override
  String get shellAllSent => 'All sent';

  @override
  String get shellNothingSent => 'Nothing sent yet';

  @override
  String get shellSentHint => 'Approved updates will show here.';

  @override
  String get shellNoMatchHint => 'Try another name or filter.';

  @override
  String get shellNoCalls => 'No calls yet';

  @override
  String get shellCallsHint => 'Online lessons will show here.';

  @override
  String get shellOtherDay => 'Choose another day.';

  @override
  String get shellNothingToGoOver => 'Nothing to go over';

  @override
  String get shellGoOverHint => 'Words from your lessons will show here.';

  @override
  String get shellNoLessonHint => 'The teacher will set the next time.';

  @override
  String get followTitle => 'Read aloud';

  @override
  String get followOpen => 'Read aloud';

  @override
  String followPage(int page) {
    return 'Page $page';
  }

  @override
  String get followPreviousPage => 'Previous page';

  @override
  String get followNextPage => 'Next page';

  @override
  String get followStart => 'Start reading';

  @override
  String get followStop => 'Stop';

  @override
  String get followStartAgain => 'Start again';

  @override
  String get followConnecting => 'Connecting…';

  @override
  String get followReady => 'Tap Start and read aloud.';

  @override
  String get followListening => 'Listening…';

  @override
  String get followMicrophoneOff => 'Turn on the microphone for this app in Settings.';

  @override
  String get followUnavailable => 'The reading helper is not available right now.';

  @override
  String get followNote => 'Trial feature. Your voice goes to the reading server to find your place. It is not saved.';
}
