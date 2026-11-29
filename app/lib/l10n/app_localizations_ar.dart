// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get appearanceOriginal => 'الأصلي · ألوان النظام';

  @override
  String get appearanceBeige => 'بيج تعلّم';

  @override
  String get callLeaveQuestion => 'هل تريد مغادرة الدرس؟';

  @override
  String get callLeaveNow => 'هل تريد مغادرة المكالمة الآن؟';

  @override
  String get callLeaveDetail => 'يبقى الدرس مفتوحًا. يمكنك العودة إليه ما دام جاريًا.';

  @override
  String get callStay => 'البقاء في الدرس';

  @override
  String get callContinue => 'متابعة';

  @override
  String get callEndEveryone => 'هل تريد إنهاء الدرس للجميع؟';

  @override
  String get callEndDetail => 'سيتم إنهاء المكالمة وحفظ ملخصك.';

  @override
  String get leaveTitle => 'الالتحاق';

  @override
  String get leaveQueue => 'طلبات المغادرة';

  @override
  String get leaveNoRequests => 'لا توجد طلبات مغادرة تنتظر التأكيد.';

  @override
  String get leaveNone => 'لا يوجد التحاق قائم لهذا الطالب.';

  @override
  String get leaveActive => 'الالتحاق قائم';

  @override
  String get leaveRequest => 'طلب المغادرة';

  @override
  String get leaveRequestDetail => 'اطلب إنهاء هذا الالتحاق. قد تستمر الدروس حتى تأكيد المغادرة. يحتفظ طفلك بسجله التعليمي.';

  @override
  String get leavePending => 'بانتظار تأكيد المغادرة';

  @override
  String get leavePendingDetail => 'يجب أن يؤكد المعلم أو فريق الدعم المخوّل المغادرة قبل أن يتمكن الطالب من استعراض مدارس أخرى.';

  @override
  String get leaveClosed => 'تم تأكيد المغادرة';

  @override
  String get leaveClosedDetail => 'يحتفظ طفلك بسجله التعليمي. استخدم خيار البحث عن مدرسة للعثور على مكان جديد.';

  @override
  String get leaveStop => 'إيقاف الدروس الآن';

  @override
  String get leaveStopDetail => 'ستتوقف الدروس الجارية الآن ويُلغى وصول المعلمين إلى سجل الطالب. تحتفظ الأسرة بحق الوصول. يبقى الالتحاق قائماً حتى تقديم طلب المغادرة وتأكيده.';

  @override
  String get leaveStopped => 'توقفت الدروس وانتهى وصول المعلمين.';

  @override
  String get leaveHelp => 'للمساعدة، شارك رقم الالتحاق هذا مع مدرستك أو جهة دعم المنصة التي تتواصل معها عادةً.';

  @override
  String get leaveReference => 'رقم الالتحاق';

  @override
  String get leaveConfirm => 'تأكيد المغادرة';

  @override
  String get leaveConfirmDetail => 'سيُغلق الالتحاق وتنتهي أي دروس متبقية وصلاحية التدريس. تحتفظ الأسرة بسجل الطالب ويمكنها البحث عن مكان جديد.';

  @override
  String get demoChooseAccount => 'اختر حسابًا تجريبيًا';

  @override
  String get demoRoleError => 'تعذّر فتح الحساب. اضغط للمحاولة مرة أخرى.';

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
  String get reading => 'قراءة';

  @override
  String get hifz => 'Hifz';

  @override
  String get both => 'Reading and hifz';

  @override
  String get sabak => 'حفظ جديد';

  @override
  String get sabqi => 'مراجعة الحفظ القريب';

  @override
  String get manzil => 'مراجعة الحفظ القديم';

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
  String get lessonCall => 'اتصل';

  @override
  String get lessonInPerson => 'حضوري';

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
  String get lessonListen => 'استمع';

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
  String get lessonSaveMark => 'تحديد';

  @override
  String get lessonWrap => 'إنهاء';

  @override
  String get lessonFinish => 'إنهاء';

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
  String get tajweed => 'التجويد';

  @override
  String get pronunciation => 'النطق';

  @override
  String get forgot => 'الحاجة إلى التلقين';

  @override
  String get wrongWord => 'خطأ في الكلمة';

  @override
  String get stopMistake => 'الوقف أو الابتداء';

  @override
  String get register => 'Register';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get present => 'حاضر';

  @override
  String get absent => 'غائب';

  @override
  String get late => 'متأخر';

  @override
  String get unknownAttendance => 'لم يُسجّل الحضور بعد';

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
  String get consentBody => 'يشارك طفلك بالصوت فقط. يظهر المعلم وحده على الكاميرا. يمكنك مشاهدة أي درس والاستماع إليه بصمت، والاطلاع على كل علامة وملاحظة، وإيقاف الدروس في أي وقت. لا تُسجّل الدروس في هذه النسخة التجريبية. سيُحذف أي تسجيل مستقبلي بعد 48 ساعة.';

  @override
  String get consentAccept => 'أنا ولي الأمر وأوافق على هذه الترتيبات للدروس.';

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
  String get inviteInstructions => 'شارك هذا الرابط الخاص مع الشخص الذي دعوته. اطلب منه فتح الرابط وتسجيل الدخول باستخدام البريد الإلكتروني الذي أدخلته.';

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
  String get familyLatest => 'آخر تحديث';

  @override
  String get familyNoSent => 'لا توجد تحديثات للدروس بعد.';

  @override
  String get familyReviewTitle => 'مراجعة التحديث لولي الأمر';

  @override
  String get familyDrafts => 'تحديثات للمراجعة';

  @override
  String get familyNoDrafts => 'لا توجد تحديثات تنتظر المراجعة.';

  @override
  String get familySent => 'أُرسل التحديث';

  @override
  String get familyFull => 'الرسالة الكاملة';

  @override
  String get familySimple => 'النسخة المبسطة';

  @override
  String get familyApprove => 'اعتماد';

  @override
  String get familyVoice => 'الاستماع إلى الرسالة';

  @override
  String get familyStop => 'إيقاف القراءة';

  @override
  String get familyVoiceUnavailable => 'لا يتوفر صوت لهذه اللغة على هذا الجهاز.';

  @override
  String familyFallback(String language) {
    return 'تفضل الأسرة لغة $language. النسخة الإنجليزية جاهزة للمراجعة. ما زال قالب $language يحتاج إلى مراجعة شخص يتقن اللغة.';
  }

  @override
  String get familyUnsupported => 'لا يتوفر قالب بلغة الأسرة المفضلة بعد. راجع النسخة الإنجليزية.';

  @override
  String get familyPreviewWarning => 'هذه معاينة. يمكن لمعلم يتقن اللغة كتابة النسختين بصياغته ثم تأكيدهما قبل الإرسال.';

  @override
  String get familyConfirmWording => 'أتقن هذه اللغة وراجعت صياغة النسختين.';

  @override
  String get familyEnglish => 'الإنجليزية';

  @override
  String get familyUrdu => 'الأردية';

  @override
  String get familyArabic => 'العربية';

  @override
  String get familyAttendance => 'حضور آخر درس';

  @override
  String get familyNoAttendance => 'لم يُستكمل أي درس بعد';

  @override
  String get familyWeekly => 'وقت القراءة هذا الأسبوع';

  @override
  String familySeconds(int count) {
    return '$count ث';
  }

  @override
  String familyHeading(String student) {
    return 'تحديث درس $student.';
  }

  @override
  String familyRange(String passage) {
    return 'مقطع الدرس: $passage.';
  }

  @override
  String familyMistakes(int count) {
    return 'عدد الأخطاء التي حددها المعلم: $count.';
  }

  @override
  String familyCommon(String types) {
    return 'أنواع الأخطاء الأكثر تكرارًا: $types.';
  }

  @override
  String familyHomework(String task) {
    return 'الواجب التالي: $task.';
  }

  @override
  String familyWhen(String date) {
    return 'الموعد: $date.';
  }

  @override
  String get familyAbsent => 'الحضور: غائب.';

  @override
  String get familyLate => 'الحضور: متأخر.';

  @override
  String get familyPresent => 'الحضور: حاضر.';

  @override
  String familySimpleMarks(int count) {
    return 'الأخطاء: $count.';
  }

  @override
  String familySimpleTask(String passage) {
    return 'للمراجعة: $passage.';
  }

  @override
  String familyVerse(String surah, String ayah) {
    return '$surah، الآية $ayah';
  }

  @override
  String familyVerses(String surah, String first, String last) {
    return '$surah، الآيات $first–$last';
  }

  @override
  String familyPassages(String first, String last) {
    return 'من $first إلى $last';
  }

  @override
  String familySurah(int number) {
    return 'السورة $number';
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
  String get twStudents => 'الطلاب';

  @override
  String get twClasses => 'الصفوف';

  @override
  String get twCalls => 'المكالمات';

  @override
  String get twUpdates => 'التحديثات';

  @override
  String get twLater => 'لاحقًا';

  @override
  String get twNeeds => 'يحتاجون إليك';

  @override
  String get twReady => 'جاهز للتدريس';

  @override
  String get twUnscheduled => 'لم تُحدّد مواعيد للدروس';

  @override
  String get twTrackGroups => 'حسب مسار التعلّم';

  @override
  String get twSearch => 'البحث عن طالب';

  @override
  String get twNoMatch => 'لا يوجد طلاب مطابقون';

  @override
  String get twTasks => 'المهام المفتوحة';

  @override
  String get twLast => 'الدرس السابق';

  @override
  String get twDrafts => 'المسودات';

  @override
  String get twSent => 'المرسلة';

  @override
  String get twPastCalls => 'المكالمات الأخيرة';

  @override
  String get twMore => 'المزيد';

  @override
  String get twClassRoster => 'قائمة الطلاب';

  @override
  String get twTodayCalls => 'مكالمات اليوم';

  @override
  String get lessonNotNow => 'ليس الآن';

  @override
  String get lessonMute => 'كتم الصوت';

  @override
  String get lessonUnmute => 'تشغيل الصوت';

  @override
  String get lessonCamera => 'الكاميرا';

  @override
  String get lessonCameraOff => 'الكاميرا متوقفة';

  @override
  String get lessonLeave => 'مغادرة';

  @override
  String get lessonWorkspace => 'مساحة العمل';

  @override
  String get lessonReturn => 'العودة إلى الدرس';

  @override
  String lessonHideFrom(String name) {
    return 'إخفاء النص عن $name';
  }

  @override
  String lessonHiddenFrom(String name) {
    return 'النص مخفي عن $name';
  }

  @override
  String lessonMarkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count علامات',
      one: 'علامة واحدة',
      zero: 'لا علامات',
    );
    return '$_temp0';
  }

  @override
  String get lessonComingBack => 'كلمات متكررة';

  @override
  String get lessonRangeTitle => 'النطاق';

  @override
  String get lessonCallNow => 'في درس الآن';

  @override
  String get lessonReconnecting => 'جارٍ إعادة الاتصال…';

  @override
  String get lessonMarksTitle => 'العلامات';

  @override
  String get lessonTools => 'أدوات الدرس';

  @override
  String get lessonAddNote => 'إضافة ملاحظة';

  @override
  String get choosePicture => 'اختر صورة';

  @override
  String get pictureCar => 'سيارة';

  @override
  String get pictureRocket => 'صاروخ';

  @override
  String get pictureKite => 'طائرة ورقية';

  @override
  String get pictureBoat => 'قارب';

  @override
  String get pictureBall => 'كرة';

  @override
  String get picturePlane => 'طائرة';

  @override
  String get pictureBike => 'دراجة';

  @override
  String get homeRead => 'اقرأ';

  @override
  String get homeGoOver => 'مراجعة';

  @override
  String get homeNoLessonTime => 'لا يوجد درس مجدول';

  @override
  String get homeFinished => 'انتهى الدرس';

  @override
  String get homeLastSix => 'آخر ستة دروس';

  @override
  String get homeFull => 'كامل';

  @override
  String get homeSimple => 'مبسّط';

  @override
  String get homeListen => 'استمع';

  @override
  String homeAyahs(String range) {
    return 'الآيات $range';
  }

  @override
  String homeAyahRange(String range) {
    return 'الآيات $range';
  }

  @override
  String get homeReadAlready => 'تمت القراءة';

  @override
  String get homeOptions => 'خيارات';

  @override
  String get homeNextLesson => 'الدرس القادم';

  @override
  String get homeNoLessons => 'لا توجد دروس بعد';

  @override
  String get twToday => 'اليوم';

  @override
  String get twTask => 'المهمة';

  @override
  String get twComingBack => 'كلمات تتكرّر';

  @override
  String get twToDo => 'مهامك';

  @override
  String get twUpNext => 'التالي';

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
