import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('ur')
  ];

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original · system colours'**
  String get appearanceOriginal;

  /// No description provided for @appearanceBeige.
  ///
  /// In en, this message translates to:
  /// **'Taallam beige'**
  String get appearanceBeige;

  /// No description provided for @callLeaveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Leave this lesson?'**
  String get callLeaveQuestion;

  /// No description provided for @callLeaveNow.
  ///
  /// In en, this message translates to:
  /// **'Leave the call now?'**
  String get callLeaveNow;

  /// No description provided for @callLeaveDetail.
  ///
  /// In en, this message translates to:
  /// **'The lesson stays open. You can rejoin while it is running.'**
  String get callLeaveDetail;

  /// No description provided for @callStay.
  ///
  /// In en, this message translates to:
  /// **'Stay in lesson'**
  String get callStay;

  /// No description provided for @callContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get callContinue;

  /// No description provided for @callEndEveryone.
  ///
  /// In en, this message translates to:
  /// **'End the lesson for everyone?'**
  String get callEndEveryone;

  /// No description provided for @callEndDetail.
  ///
  /// In en, this message translates to:
  /// **'This closes the call and saves your wrap-up.'**
  String get callEndDetail;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Enrolment'**
  String get leaveTitle;

  /// No description provided for @leaveQueue.
  ///
  /// In en, this message translates to:
  /// **'Departure requests'**
  String get leaveQueue;

  /// No description provided for @leaveNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No departures awaiting confirmation.'**
  String get leaveNoRequests;

  /// No description provided for @leaveNone.
  ///
  /// In en, this message translates to:
  /// **'No open enrolment for this pupil.'**
  String get leaveNone;

  /// No description provided for @leaveActive.
  ///
  /// In en, this message translates to:
  /// **'Currently enrolled'**
  String get leaveActive;

  /// No description provided for @leaveRequest.
  ///
  /// In en, this message translates to:
  /// **'Request to leave'**
  String get leaveRequest;

  /// No description provided for @leaveRequestDetail.
  ///
  /// In en, this message translates to:
  /// **'Ask to end this enrolment. Lessons may continue until the departure is confirmed. Your child keeps their learning record.'**
  String get leaveRequestDetail;

  /// No description provided for @leavePending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting departure confirmation'**
  String get leavePending;

  /// No description provided for @leavePendingDetail.
  ///
  /// In en, this message translates to:
  /// **'The teacher or authorised support must confirm before this pupil can browse other madrasas.'**
  String get leavePendingDetail;

  /// No description provided for @leaveClosed.
  ///
  /// In en, this message translates to:
  /// **'Departure confirmed'**
  String get leaveClosed;

  /// No description provided for @leaveClosedDetail.
  ///
  /// In en, this message translates to:
  /// **'Your child keeps their learning record. Use Find a madrasa to look for a new place.'**
  String get leaveClosedDetail;

  /// No description provided for @leaveStop.
  ///
  /// In en, this message translates to:
  /// **'Stop lessons now'**
  String get leaveStop;

  /// No description provided for @leaveStopDetail.
  ///
  /// In en, this message translates to:
  /// **'End live lessons now and remove teaching access to this pupil’s record. The family keeps access. The enrolment stays open until departure is requested and confirmed.'**
  String get leaveStopDetail;

  /// No description provided for @leaveStopped.
  ///
  /// In en, this message translates to:
  /// **'Lessons stopped. Teaching access has ended.'**
  String get leaveStopped;

  /// No description provided for @leaveHelp.
  ///
  /// In en, this message translates to:
  /// **'For help, share this enrolment reference with your madrasa or your usual platform support contact.'**
  String get leaveHelp;

  /// No description provided for @leaveReference.
  ///
  /// In en, this message translates to:
  /// **'Enrolment reference'**
  String get leaveReference;

  /// No description provided for @leaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm departure'**
  String get leaveConfirm;

  /// No description provided for @leaveConfirmDetail.
  ///
  /// In en, this message translates to:
  /// **'Close this enrolment and end any remaining lessons and teaching access. The family keeps the pupil’s record and can look for a new place.'**
  String get leaveConfirmDetail;

  /// No description provided for @demoChooseAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose a demo account'**
  String get demoChooseAccount;

  /// No description provided for @demoRoleError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this account. Tap to try again.'**
  String get demoRoleError;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Madrasa'**
  String get title;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @teacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get teacher;

  /// No description provided for @student.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get student;

  /// No description provided for @parent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get parent;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Organiser'**
  String get admin;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check your details and try again.'**
  String get signInFailed;

  /// No description provided for @wrongApp.
  ///
  /// In en, this message translates to:
  /// **'Open the other Madrasa app to use this account.'**
  String get wrongApp;

  /// No description provided for @missingConfig.
  ///
  /// In en, this message translates to:
  /// **'Set the Supabase connection in the app environment and rebuild.'**
  String get missingConfig;

  /// No description provided for @pupils.
  ///
  /// In en, this message translates to:
  /// **'My pupils'**
  String get pupils;

  /// No description provided for @children.
  ///
  /// In en, this message translates to:
  /// **'My children'**
  String get children;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today’s task'**
  String get today;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Learning record'**
  String get record;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this record.'**
  String get unavailable;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'No pupils yet'**
  String get empty;

  /// No description provided for @noTask.
  ///
  /// In en, this message translates to:
  /// **'No task set yet'**
  String get noTask;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reading;

  /// No description provided for @hifz.
  ///
  /// In en, this message translates to:
  /// **'Hifz'**
  String get hifz;

  /// No description provided for @both.
  ///
  /// In en, this message translates to:
  /// **'Reading and hifz'**
  String get both;

  /// No description provided for @sabak.
  ///
  /// In en, this message translates to:
  /// **'New memorisation'**
  String get sabak;

  /// No description provided for @sabqi.
  ///
  /// In en, this message translates to:
  /// **'Recent revision'**
  String get sabqi;

  /// No description provided for @manzil.
  ///
  /// In en, this message translates to:
  /// **'Older revision'**
  String get manzil;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @needsRepeat.
  ///
  /// In en, this message translates to:
  /// **'Needs repeat'**
  String get needsRepeat;

  /// No description provided for @readThis.
  ///
  /// In en, this message translates to:
  /// **'I’ve read this'**
  String get readThis;

  /// No description provided for @workspace.
  ///
  /// In en, this message translates to:
  /// **'Teaching workspace'**
  String get workspace;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fullName;

  /// No description provided for @range.
  ///
  /// In en, this message translates to:
  /// **'Assigned range'**
  String get range;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Lesson history'**
  String get history;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No lessons yet'**
  String get noHistory;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @lessonCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get lessonCall;

  /// No description provided for @lessonInPerson.
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get lessonInPerson;

  /// No description provided for @lessonOnlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Live lesson'**
  String get lessonOnlineTitle;

  /// No description provided for @lessonInPersonTitle.
  ///
  /// In en, this message translates to:
  /// **'In-person lesson'**
  String get lessonInPersonTitle;

  /// No description provided for @lessonIncoming.
  ///
  /// In en, this message translates to:
  /// **'Your teacher is calling'**
  String get lessonIncoming;

  /// No description provided for @lessonActive.
  ///
  /// In en, this message translates to:
  /// **'Lesson in progress'**
  String get lessonActive;

  /// No description provided for @lessonAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get lessonAnswer;

  /// No description provided for @lessonRejoin.
  ///
  /// In en, this message translates to:
  /// **'Rejoin lesson'**
  String get lessonRejoin;

  /// No description provided for @lessonListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get lessonListen;

  /// No description provided for @lessonRange.
  ///
  /// In en, this message translates to:
  /// **'Set reading range'**
  String get lessonRange;

  /// No description provided for @lessonTapStart.
  ///
  /// In en, this message translates to:
  /// **'Tap the first word'**
  String get lessonTapStart;

  /// No description provided for @lessonTapEnd.
  ///
  /// In en, this message translates to:
  /// **'Tap the last word'**
  String get lessonTapEnd;

  /// No description provided for @lessonWrongOrder.
  ///
  /// In en, this message translates to:
  /// **'Choose an end word after the start word.'**
  String get lessonWrongOrder;

  /// No description provided for @lessonMistake.
  ///
  /// In en, this message translates to:
  /// **'Mark a mistake'**
  String get lessonMistake;

  /// No description provided for @lessonTajweed.
  ///
  /// In en, this message translates to:
  /// **'Tajweed'**
  String get lessonTajweed;

  /// No description provided for @lessonPronunciation.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation'**
  String get lessonPronunciation;

  /// No description provided for @lessonForgot.
  ///
  /// In en, this message translates to:
  /// **'Needed a prompt'**
  String get lessonForgot;

  /// No description provided for @lessonWrongWord.
  ///
  /// In en, this message translates to:
  /// **'Wrong or skipped word'**
  String get lessonWrongWord;

  /// No description provided for @lessonStop.
  ///
  /// In en, this message translates to:
  /// **'Stopping or starting'**
  String get lessonStop;

  /// No description provided for @lessonNote.
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get lessonNote;

  /// No description provided for @lessonSaveMark.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get lessonSaveMark;

  /// No description provided for @lessonWrap.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get lessonWrap;

  /// No description provided for @lessonFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get lessonFinish;

  /// No description provided for @lessonHide.
  ///
  /// In en, this message translates to:
  /// **'Hide text on student’s screen'**
  String get lessonHide;

  /// No description provided for @lessonTextHidden.
  ///
  /// In en, this message translates to:
  /// **'Recite from memory'**
  String get lessonTextHidden;

  /// No description provided for @lessonNext.
  ///
  /// In en, this message translates to:
  /// **'Next task'**
  String get lessonNext;

  /// No description provided for @lessonFirst.
  ///
  /// In en, this message translates to:
  /// **'First word ID'**
  String get lessonFirst;

  /// No description provided for @lessonLast.
  ///
  /// In en, this message translates to:
  /// **'Last word ID'**
  String get lessonLast;

  /// No description provided for @lessonDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get lessonDue;

  /// No description provided for @lessonDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get lessonDate;

  /// No description provided for @lessonGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade each task'**
  String get lessonGrade;

  /// No description provided for @lessonGradeRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a grade for each task.'**
  String get lessonGradeRequired;

  /// No description provided for @lessonInvalidWords.
  ///
  /// In en, this message translates to:
  /// **'Choose two valid words in reading order.'**
  String get lessonInvalidWords;

  /// No description provided for @lessonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this change. Try again.'**
  String get lessonUnavailable;

  /// No description provided for @lessonMediaError.
  ///
  /// In en, this message translates to:
  /// **'Call media is unavailable. Check device permissions and try again.'**
  String get lessonMediaError;

  /// No description provided for @lessonConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting the call…'**
  String get lessonConnecting;

  /// No description provided for @lessonConnected.
  ///
  /// In en, this message translates to:
  /// **'Call connected'**
  String get lessonConnected;

  /// No description provided for @lessonParentHere.
  ///
  /// In en, this message translates to:
  /// **'Parent listening'**
  String get lessonParentHere;

  /// No description provided for @lessonPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String lessonPage(int page);

  /// No description provided for @lessonPrevPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get lessonPrevPage;

  /// No description provided for @lessonNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get lessonNextPage;

  /// No description provided for @lessonWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the student'**
  String get lessonWaiting;

  /// No description provided for @lessonJoinError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the lesson.'**
  String get lessonJoinError;

  /// No description provided for @lessonTaskKind.
  ///
  /// In en, this message translates to:
  /// **'Task type'**
  String get lessonTaskKind;

  /// No description provided for @lessonEnded.
  ///
  /// In en, this message translates to:
  /// **'Lesson ended'**
  String get lessonEnded;

  /// No description provided for @lessonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get lessonCancel;

  /// No description provided for @lessonPickTrack.
  ///
  /// In en, this message translates to:
  /// **'Choose the lesson track'**
  String get lessonPickTrack;

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @repeatedWords.
  ///
  /// In en, this message translates to:
  /// **'Repeated words'**
  String get repeatedWords;

  /// No description provided for @lastLessonWords.
  ///
  /// In en, this message translates to:
  /// **'Words from the last lesson'**
  String get lastLessonWords;

  /// No description provided for @repeatedTypes.
  ///
  /// In en, this message translates to:
  /// **'Recurring mistakes'**
  String get repeatedTypes;

  /// No description provided for @markHistory.
  ///
  /// In en, this message translates to:
  /// **'Marks on the Quran'**
  String get markHistory;

  /// No description provided for @profileNotes.
  ///
  /// In en, this message translates to:
  /// **'Teacher notes'**
  String get profileNotes;

  /// No description provided for @knowledge.
  ///
  /// In en, this message translates to:
  /// **'What I know'**
  String get knowledge;

  /// No description provided for @know.
  ///
  /// In en, this message translates to:
  /// **'Know'**
  String get know;

  /// No description provided for @dontKnow.
  ///
  /// In en, this message translates to:
  /// **'Still learning'**
  String get dontKnow;

  /// No description provided for @strength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get strength;

  /// No description provided for @weakness.
  ///
  /// In en, this message translates to:
  /// **'Needs work'**
  String get weakness;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @tajweed.
  ///
  /// In en, this message translates to:
  /// **'Tajweed'**
  String get tajweed;

  /// No description provided for @pronunciation.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation'**
  String get pronunciation;

  /// No description provided for @forgot.
  ///
  /// In en, this message translates to:
  /// **'Needed prompting'**
  String get forgot;

  /// No description provided for @wrongWord.
  ///
  /// In en, this message translates to:
  /// **'Wrong word'**
  String get wrongWord;

  /// No description provided for @stopMistake.
  ///
  /// In en, this message translates to:
  /// **'Stopping or starting'**
  String get stopMistake;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @present.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get present;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get late;

  /// No description provided for @unknownAttendance.
  ///
  /// In en, this message translates to:
  /// **'Awaiting attendance'**
  String get unknownAttendance;

  /// No description provided for @noLessonsOnDate.
  ///
  /// In en, this message translates to:
  /// **'No lessons on this date'**
  String get noLessonsOnDate;

  /// No description provided for @correctionLog.
  ///
  /// In en, this message translates to:
  /// **'Attendance changes'**
  String get correctionLog;

  /// No description provided for @noChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes yet'**
  String get noChanges;

  /// No description provided for @needsHelp.
  ///
  /// In en, this message translates to:
  /// **'Needs help'**
  String get needsHelp;

  /// No description provided for @noHelpFlags.
  ///
  /// In en, this message translates to:
  /// **'No pupils flagged'**
  String get noHelpFlags;

  /// No description provided for @missedLesson.
  ///
  /// In en, this message translates to:
  /// **'Missed a lesson'**
  String get missedLesson;

  /// No description provided for @repeatTasks.
  ///
  /// In en, this message translates to:
  /// **'Two tasks need repeating'**
  String get repeatTasks;

  /// No description provided for @startCall.
  ///
  /// In en, this message translates to:
  /// **'Call student'**
  String get startCall;

  /// No description provided for @startInPerson.
  ///
  /// In en, this message translates to:
  /// **'Start in-person lesson'**
  String get startInPerson;

  /// No description provided for @profileDetails.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileDetails;

  /// No description provided for @changeTeacher.
  ///
  /// In en, this message translates to:
  /// **'Change teacher'**
  String get changeTeacher;

  /// No description provided for @teacherCode.
  ///
  /// In en, this message translates to:
  /// **'Individual teacher ID'**
  String get teacherCode;

  /// No description provided for @noOtherTeachers.
  ///
  /// In en, this message translates to:
  /// **'No other teachers available'**
  String get noOtherTeachers;

  /// No description provided for @wordInLessons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 lesson} other{In {count} lessons}}'**
  String wordInLessons(int count);

  /// No description provided for @typeCount.
  ///
  /// In en, this message translates to:
  /// **'{type} · {count} of {total} marks'**
  String typeCount(String type, int count, int total);

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String pageNumber(int number);

  /// No description provided for @minutesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesCount(int count);

  /// No description provided for @dueBy.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueBy(String date);

  /// No description provided for @readOn.
  ///
  /// In en, this message translates to:
  /// **'Read {date}'**
  String readOn(String date);

  /// No description provided for @markCount.
  ///
  /// In en, this message translates to:
  /// **'{count} marks'**
  String markCount(int count);

  /// No description provided for @inPerson.
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get inPerson;

  /// No description provided for @onlineLesson.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineLesson;

  /// No description provided for @noMarks.
  ///
  /// In en, this message translates to:
  /// **'No marks'**
  String get noMarks;

  /// No description provided for @noNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noNotes;

  /// No description provided for @noKnowledge.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get noKnowledge;

  /// No description provided for @noPractice.
  ///
  /// In en, this message translates to:
  /// **'No words to revisit'**
  String get noPractice;

  /// No description provided for @currentTeachers.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get currentTeachers;

  /// No description provided for @currentParents.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get currentParents;

  /// No description provided for @madani15.
  ///
  /// In en, this message translates to:
  /// **'Madani · 15 lines'**
  String get madani15;

  /// No description provided for @indopak15.
  ///
  /// In en, this message translates to:
  /// **'IndoPak · 15 lines'**
  String get indopak15;

  /// No description provided for @indopak13.
  ///
  /// In en, this message translates to:
  /// **'IndoPak · 13 lines'**
  String get indopak13;

  /// No description provided for @pendingTask.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get pendingTask;

  /// No description provided for @saveItem.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveItem;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @addKnowItem.
  ///
  /// In en, this message translates to:
  /// **'Add learning item'**
  String get addKnowItem;

  /// No description provided for @itemLabel.
  ///
  /// In en, this message translates to:
  /// **'Learning item'**
  String get itemLabel;

  /// No description provided for @notesOrItems.
  ///
  /// In en, this message translates to:
  /// **'Notes and learning items'**
  String get notesOrItems;

  /// No description provided for @taskHistory.
  ///
  /// In en, this message translates to:
  /// **'Previous tasks'**
  String get taskHistory;

  /// No description provided for @quranReader.
  ///
  /// In en, this message translates to:
  /// **'Quran reader'**
  String get quranReader;

  /// No description provided for @quranEnglishTranslation.
  ///
  /// In en, this message translates to:
  /// **'English verse translation'**
  String get quranEnglishTranslation;

  /// No description provided for @quranChooseSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get quranChooseSurah;

  /// No description provided for @quranPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get quranPreviousPage;

  /// No description provided for @quranNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get quranNextPage;

  /// No description provided for @quranPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String quranPageLabel(int page);

  /// No description provided for @quranVerseLabel.
  ///
  /// In en, this message translates to:
  /// **'Verse {reference}'**
  String quranVerseLabel(String reference);

  /// No description provided for @quranMeaningUnavailable.
  ///
  /// In en, this message translates to:
  /// **'An English meaning for this word is unavailable in this edition.'**
  String get quranMeaningUnavailable;

  /// No description provided for @quranPageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This page is outside the installed selection.'**
  String get quranPageUnavailable;

  /// No description provided for @quranLayoutUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This layout is unavailable in the installed edition.'**
  String get quranLayoutUnavailable;

  /// No description provided for @quranClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get quranClose;

  /// No description provided for @quranTextHidden.
  ///
  /// In en, this message translates to:
  /// **'Text hidden'**
  String get quranTextHidden;

  /// No description provided for @quranTranslationCredit.
  ///
  /// In en, this message translates to:
  /// **'Translation by Talal Itani, ClearQuran.com'**
  String get quranTranslationCredit;

  /// No description provided for @quranZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Enlarge page'**
  String get quranZoomIn;

  /// No description provided for @quranZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Fit page'**
  String get quranZoomOut;

  /// No description provided for @quranWordLabel.
  ///
  /// In en, this message translates to:
  /// **'{word}, {reference}'**
  String quranWordLabel(String word, String reference);

  /// No description provided for @quranJump.
  ///
  /// In en, this message translates to:
  /// **'Go to surah'**
  String get quranJump;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @confirmEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email, then sign in.'**
  String get confirmEmail;

  /// No description provided for @deviceCode.
  ///
  /// In en, this message translates to:
  /// **'Child’s sign-in code'**
  String get deviceCode;

  /// No description provided for @useDeviceCode.
  ///
  /// In en, this message translates to:
  /// **'Use a child’s code'**
  String get useDeviceCode;

  /// No description provided for @createMadrasa.
  ///
  /// In en, this message translates to:
  /// **'Register a madrasa'**
  String get createMadrasa;

  /// No description provided for @individualTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teach independently'**
  String get individualTeacher;

  /// No description provided for @acceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Accept invitation'**
  String get acceptInvite;

  /// No description provided for @orgName.
  ///
  /// In en, this message translates to:
  /// **'Madrasa or teaching name'**
  String get orgName;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get country;

  /// No description provided for @consentBody.
  ///
  /// In en, this message translates to:
  /// **'Your child uses audio only. Only the teacher is on camera. You can watch and listen silently, see every mark and note, and stop lessons at any time. This pilot does not record lessons. Any future recording will expire after 48 hours.'**
  String get consentBody;

  /// No description provided for @consentAccept.
  ///
  /// In en, this message translates to:
  /// **'I am the guardian and agree to these lesson arrangements.'**
  String get consentAccept;

  /// No description provided for @inviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invitation code'**
  String get inviteCode;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Preferred language'**
  String get language;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @invitePupil.
  ///
  /// In en, this message translates to:
  /// **'Invite a family'**
  String get invitePupil;

  /// No description provided for @inviteStaff.
  ///
  /// In en, this message translates to:
  /// **'Invite a teacher'**
  String get inviteStaff;

  /// No description provided for @guardianEmail.
  ///
  /// In en, this message translates to:
  /// **'Parent’s email'**
  String get guardianEmail;

  /// No description provided for @selectTeacher.
  ///
  /// In en, this message translates to:
  /// **'Assigned teacher'**
  String get selectTeacher;

  /// No description provided for @track.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get track;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @inviteInstructions.
  ///
  /// In en, this message translates to:
  /// **'Share this private link with the person you invited. Ask them to open it and sign in with the email address you entered.'**
  String get inviteInstructions;

  /// No description provided for @deviceInstructions.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on the child’s sign-in screen within ten minutes.'**
  String get deviceInstructions;

  /// No description provided for @failedAction.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t complete this action. Check the details and try again.'**
  String get failedAction;

  /// No description provided for @reader.
  ///
  /// In en, this message translates to:
  /// **'Quran reader'**
  String get reader;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'Teaching tools'**
  String get tools;

  /// No description provided for @unlockFamily.
  ///
  /// In en, this message translates to:
  /// **'Unlock parent view'**
  String get unlockFamily;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @lessonTab.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lessonTab;

  /// No description provided for @progressTab.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTab;

  /// No description provided for @memorised.
  ///
  /// In en, this message translates to:
  /// **'Memorised so far'**
  String get memorised;

  /// No description provided for @noMemorised.
  ///
  /// In en, this message translates to:
  /// **'Completed new portions will appear here.'**
  String get noMemorised;

  /// No description provided for @familyLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest update'**
  String get familyLatest;

  /// No description provided for @familyNoSent.
  ///
  /// In en, this message translates to:
  /// **'No lesson updates yet.'**
  String get familyNoSent;

  /// No description provided for @familyReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review parent update'**
  String get familyReviewTitle;

  /// No description provided for @familyDrafts.
  ///
  /// In en, this message translates to:
  /// **'Updates to review'**
  String get familyDrafts;

  /// No description provided for @familyNoDrafts.
  ///
  /// In en, this message translates to:
  /// **'No updates awaiting review.'**
  String get familyNoDrafts;

  /// No description provided for @familySent.
  ///
  /// In en, this message translates to:
  /// **'Update sent'**
  String get familySent;

  /// No description provided for @familyFull.
  ///
  /// In en, this message translates to:
  /// **'Full message'**
  String get familyFull;

  /// No description provided for @familySimple.
  ///
  /// In en, this message translates to:
  /// **'Simple version'**
  String get familySimple;

  /// No description provided for @familyApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get familyApprove;

  /// No description provided for @familyVoice.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get familyVoice;

  /// No description provided for @familyStop.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get familyStop;

  /// No description provided for @familyVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A voice for this language is unavailable on this device.'**
  String get familyVoiceUnavailable;

  /// No description provided for @familyFallback.
  ///
  /// In en, this message translates to:
  /// **'The family prefers {language}. English is ready to review. A fluent speaker still needs to check the {language} template.'**
  String familyFallback(String language);

  /// No description provided for @familyUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The family\'s preferred language has no template yet. Review the English version.'**
  String get familyUnsupported;

  /// No description provided for @familyPreviewWarning.
  ///
  /// In en, this message translates to:
  /// **'Preview only. A fluent teacher can write both versions in this language, then confirm the wording before sending.'**
  String get familyPreviewWarning;

  /// No description provided for @familyConfirmWording.
  ///
  /// In en, this message translates to:
  /// **'I am fluent in this language and have checked both versions.'**
  String get familyConfirmWording;

  /// No description provided for @familyEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get familyEnglish;

  /// No description provided for @familyUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get familyUrdu;

  /// No description provided for @familyArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get familyArabic;

  /// No description provided for @familyAttendance.
  ///
  /// In en, this message translates to:
  /// **'Last attendance'**
  String get familyAttendance;

  /// No description provided for @familyNoAttendance.
  ///
  /// In en, this message translates to:
  /// **'No completed lessons yet'**
  String get familyNoAttendance;

  /// No description provided for @familyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Reading time this week'**
  String get familyWeekly;

  /// No description provided for @familySeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String familySeconds(int count);

  /// No description provided for @familyHeading.
  ///
  /// In en, this message translates to:
  /// **'Lesson update for {student}.'**
  String familyHeading(String student);

  /// No description provided for @familyRange.
  ///
  /// In en, this message translates to:
  /// **'Lesson passage: {passage}.'**
  String familyRange(String passage);

  /// No description provided for @familyMistakes.
  ///
  /// In en, this message translates to:
  /// **'Mistakes marked: {count}.'**
  String familyMistakes(int count);

  /// No description provided for @familyCommon.
  ///
  /// In en, this message translates to:
  /// **'Most frequent: {types}.'**
  String familyCommon(String types);

  /// No description provided for @familyHomework.
  ///
  /// In en, this message translates to:
  /// **'Next task: {task}.'**
  String familyHomework(String task);

  /// No description provided for @familyWhen.
  ///
  /// In en, this message translates to:
  /// **'Due {date}.'**
  String familyWhen(String date);

  /// No description provided for @familyAbsent.
  ///
  /// In en, this message translates to:
  /// **'Attendance: absent.'**
  String get familyAbsent;

  /// No description provided for @familyLate.
  ///
  /// In en, this message translates to:
  /// **'Attendance: late.'**
  String get familyLate;

  /// No description provided for @familyPresent.
  ///
  /// In en, this message translates to:
  /// **'Attendance: present.'**
  String get familyPresent;

  /// No description provided for @familySimpleMarks.
  ///
  /// In en, this message translates to:
  /// **'Marked mistakes: {count}.'**
  String familySimpleMarks(int count);

  /// No description provided for @familySimpleTask.
  ///
  /// In en, this message translates to:
  /// **'Practise {passage}.'**
  String familySimpleTask(String passage);

  /// No description provided for @familyVerse.
  ///
  /// In en, this message translates to:
  /// **'{surah}, ayah {ayah}'**
  String familyVerse(String surah, String ayah);

  /// No description provided for @familyVerses.
  ///
  /// In en, this message translates to:
  /// **'{surah}, ayahs {first}–{last}'**
  String familyVerses(String surah, String first, String last);

  /// No description provided for @familyPassages.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String familyPassages(String first, String last);

  /// No description provided for @familySurah.
  ///
  /// In en, this message translates to:
  /// **'Surah {number}'**
  String familySurah(int number);

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline request'**
  String get decline;

  /// No description provided for @pupilName.
  ///
  /// In en, this message translates to:
  /// **'Pupil’s name'**
  String get pupilName;

  /// No description provided for @requestPlace.
  ///
  /// In en, this message translates to:
  /// **'Request a place'**
  String get requestPlace;

  /// No description provided for @requestedPlace.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get requestedPlace;

  /// No description provided for @joinRequests.
  ///
  /// In en, this message translates to:
  /// **'Joining requests'**
  String get joinRequests;

  /// No description provided for @findMadrasa.
  ///
  /// In en, this message translates to:
  /// **'Find a madrasa'**
  String get findMadrasa;

  /// No description provided for @noEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet'**
  String get noEntries;

  /// No description provided for @moveTeacher.
  ///
  /// In en, this message translates to:
  /// **'Move to an invited teacher'**
  String get moveTeacher;

  /// No description provided for @replacingTeacher.
  ///
  /// In en, this message translates to:
  /// **'Current teacher'**
  String get replacingTeacher;

  /// No description provided for @confirmTransfer.
  ///
  /// In en, this message translates to:
  /// **'I agree to end this assignment and share the existing learning record with the invited teacher.'**
  String get confirmTransfer;

  /// No description provided for @joinFamily.
  ///
  /// In en, this message translates to:
  /// **'Create a family account'**
  String get joinFamily;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Open Quran'**
  String get readOnly;

  /// No description provided for @lessonHeardTasks.
  ///
  /// In en, this message translates to:
  /// **'Grade the parts heard today. Leave the others open.'**
  String get lessonHeardTasks;

  /// No description provided for @lessonExtraRevision.
  ///
  /// In en, this message translates to:
  /// **'Also set revision'**
  String get lessonExtraRevision;

  /// No description provided for @lessonNextTasks.
  ///
  /// In en, this message translates to:
  /// **'Next tasks'**
  String get lessonNextTasks;

  /// No description provided for @demoInvitation.
  ///
  /// In en, this message translates to:
  /// **'Enter your invitation to open the Madrasa demo.'**
  String get demoInvitation;

  /// No description provided for @demoInviteError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the demo. Check the invitation and your connection.'**
  String get demoInviteError;

  /// No description provided for @manageTeachers.
  ///
  /// In en, this message translates to:
  /// **'Manage teachers'**
  String get manageTeachers;

  /// No description provided for @stopLessons.
  ///
  /// In en, this message translates to:
  /// **'Stop lessons with this teacher'**
  String get stopLessons;

  /// No description provided for @stopLessonsDetail.
  ///
  /// In en, this message translates to:
  /// **'Any lesson with this teacher will end. They will lose access to your child’s record. Your family will keep all progress and can choose another teacher later.'**
  String get stopLessonsDetail;

  /// No description provided for @shareWithTeacher.
  ///
  /// In en, this message translates to:
  /// **'I agree to share this pupil’s existing learning record with the invited teacher.'**
  String get shareWithTeacher;

  /// No description provided for @twStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get twStudents;

  /// No description provided for @twClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get twClasses;

  /// No description provided for @twCalls.
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get twCalls;

  /// No description provided for @twUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get twUpdates;

  /// No description provided for @twLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get twLater;

  /// No description provided for @twNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get twNeeds;

  /// No description provided for @twReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to teach'**
  String get twReady;

  /// No description provided for @twUnscheduled.
  ///
  /// In en, this message translates to:
  /// **'No lesson times set'**
  String get twUnscheduled;

  /// No description provided for @twTrackGroups.
  ///
  /// In en, this message translates to:
  /// **'By learning track'**
  String get twTrackGroups;

  /// No description provided for @twSearch.
  ///
  /// In en, this message translates to:
  /// **'Search students'**
  String get twSearch;

  /// No description provided for @twNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No matching students'**
  String get twNoMatch;

  /// No description provided for @twTasks.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get twTasks;

  /// No description provided for @twLast.
  ///
  /// In en, this message translates to:
  /// **'Last lesson'**
  String get twLast;

  /// No description provided for @twDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get twDrafts;

  /// No description provided for @twSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get twSent;

  /// No description provided for @twPastCalls.
  ///
  /// In en, this message translates to:
  /// **'Recent calls'**
  String get twPastCalls;

  /// No description provided for @twMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get twMore;

  /// No description provided for @twClassRoster.
  ///
  /// In en, this message translates to:
  /// **'Roster'**
  String get twClassRoster;

  /// No description provided for @twTodayCalls.
  ///
  /// In en, this message translates to:
  /// **'Calls today'**
  String get twTodayCalls;

  /// No description provided for @lessonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get lessonNotNow;

  /// No description provided for @lessonMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get lessonMute;

  /// No description provided for @lessonUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get lessonUnmute;

  /// No description provided for @lessonCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get lessonCamera;

  /// No description provided for @lessonCameraOff.
  ///
  /// In en, this message translates to:
  /// **'Camera off'**
  String get lessonCameraOff;

  /// No description provided for @lessonLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get lessonLeave;

  /// No description provided for @lessonWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get lessonWorkspace;

  /// No description provided for @lessonReturn.
  ///
  /// In en, this message translates to:
  /// **'Back to lesson'**
  String get lessonReturn;

  /// No description provided for @lessonHideFrom.
  ///
  /// In en, this message translates to:
  /// **'Hide from {name}'**
  String lessonHideFrom(String name);

  /// No description provided for @lessonHiddenFrom.
  ///
  /// In en, this message translates to:
  /// **'Hidden from {name}'**
  String lessonHiddenFrom(String name);

  /// No description provided for @lessonMarkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No marks} =1{1 mark} other{{count} marks}}'**
  String lessonMarkCount(int count);

  /// No description provided for @lessonComingBack.
  ///
  /// In en, this message translates to:
  /// **'Coming back'**
  String get lessonComingBack;

  /// No description provided for @lessonRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get lessonRangeTitle;

  /// No description provided for @lessonCallNow.
  ///
  /// In en, this message translates to:
  /// **'In a lesson now'**
  String get lessonCallNow;

  /// No description provided for @lessonReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get lessonReconnecting;

  /// No description provided for @lessonMarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get lessonMarksTitle;

  /// No description provided for @lessonTools.
  ///
  /// In en, this message translates to:
  /// **'Lesson tools'**
  String get lessonTools;

  /// No description provided for @lessonAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get lessonAddNote;

  /// No description provided for @choosePicture.
  ///
  /// In en, this message translates to:
  /// **'Choose picture'**
  String get choosePicture;

  /// No description provided for @pictureCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get pictureCar;

  /// No description provided for @pictureRocket.
  ///
  /// In en, this message translates to:
  /// **'Rocket'**
  String get pictureRocket;

  /// No description provided for @pictureKite.
  ///
  /// In en, this message translates to:
  /// **'Kite'**
  String get pictureKite;

  /// No description provided for @pictureBoat.
  ///
  /// In en, this message translates to:
  /// **'Boat'**
  String get pictureBoat;

  /// No description provided for @pictureBall.
  ///
  /// In en, this message translates to:
  /// **'Ball'**
  String get pictureBall;

  /// No description provided for @picturePlane.
  ///
  /// In en, this message translates to:
  /// **'Plane'**
  String get picturePlane;

  /// No description provided for @pictureBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get pictureBike;

  /// No description provided for @homeRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get homeRead;

  /// No description provided for @homeGoOver.
  ///
  /// In en, this message translates to:
  /// **'Go over'**
  String get homeGoOver;

  /// No description provided for @homeNoLessonTime.
  ///
  /// In en, this message translates to:
  /// **'No lesson scheduled'**
  String get homeNoLessonTime;

  /// No description provided for @homeFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get homeFinished;

  /// No description provided for @homeLastSix.
  ///
  /// In en, this message translates to:
  /// **'Last six lessons'**
  String get homeLastSix;

  /// No description provided for @homeFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get homeFull;

  /// No description provided for @homeSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get homeSimple;

  /// No description provided for @homeListen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get homeListen;

  /// No description provided for @homeAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayah {range}'**
  String homeAyahs(String range);

  /// No description provided for @homeAyahRange.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {range}'**
  String homeAyahRange(String range);

  /// No description provided for @homeReadAlready.
  ///
  /// In en, this message translates to:
  /// **'Marked as read'**
  String get homeReadAlready;

  /// No description provided for @homeOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get homeOptions;

  /// No description provided for @homeNextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get homeNextLesson;

  /// No description provided for @homeNoLessons.
  ///
  /// In en, this message translates to:
  /// **'No lessons yet'**
  String get homeNoLessons;

  /// No description provided for @twToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get twToday;

  /// No description provided for @twTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get twTask;

  /// No description provided for @twComingBack.
  ///
  /// In en, this message translates to:
  /// **'Coming back'**
  String get twComingBack;

  /// No description provided for @twToDo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get twToDo;

  /// No description provided for @twUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get twUpNext;

  /// No description provided for @rangeAcrossSurahs.
  ///
  /// In en, this message translates to:
  /// **'{firstSurah} {firstAyah} – {lastSurah} {lastAyah}'**
  String rangeAcrossSurahs(String firstSurah, String firstAyah, String lastSurah, String lastAyah);

  /// No description provided for @updateRead.
  ///
  /// In en, this message translates to:
  /// **'{student} read {passage} {when}.'**
  String updateRead(String student, String passage, String when);

  /// No description provided for @updateCame.
  ///
  /// In en, this message translates to:
  /// **'{student} came to the lesson {when}.'**
  String updateCame(String student, String when);

  /// No description provided for @updateLateRead.
  ///
  /// In en, this message translates to:
  /// **'{student} came late {when} and read {passage}.'**
  String updateLateRead(String student, String when, String passage);

  /// No description provided for @updateLate.
  ///
  /// In en, this message translates to:
  /// **'{student} came late to the lesson {when}.'**
  String updateLate(String student, String when);

  /// No description provided for @updateAbsent.
  ///
  /// In en, this message translates to:
  /// **'{student} missed the lesson {when}.'**
  String updateAbsent(String student, String when);

  /// No description provided for @updateToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get updateToday;

  /// No description provided for @updateOnDay.
  ///
  /// In en, this message translates to:
  /// **'on {day}'**
  String updateOnDay(String day);

  /// No description provided for @updateNoMistakes.
  ///
  /// In en, this message translates to:
  /// **'No mistakes were marked.'**
  String get updateNoMistakes;

  /// No description provided for @updateMistakes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One mistake to go over: {focus}.} other{{count} mistakes to go over, mostly {focus}.}}'**
  String updateMistakes(int count, String focus);

  /// No description provided for @updateFocus.
  ///
  /// In en, this message translates to:
  /// **'{type, select, tajweed{tajweed} pronunciation{pronunciation} forgot{remembering the words} wrongWord{reading the right word} stop{where to stop and start} other{{type}}}'**
  String updateFocus(String type);

  /// No description provided for @updateAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String updateAnd(String first, String second);

  /// No description provided for @updateNext.
  ///
  /// In en, this message translates to:
  /// **'Next {kind}: {passage}.'**
  String updateNext(String kind, String passage);

  /// No description provided for @updateNextBy.
  ///
  /// In en, this message translates to:
  /// **'Next {kind}: {passage}, by {day}.'**
  String updateNextBy(String kind, String passage, String day);

  /// No description provided for @updateSimpleCame.
  ///
  /// In en, this message translates to:
  /// **'{student} came today.'**
  String updateSimpleCame(String student);

  /// No description provided for @updateSimpleCameOn.
  ///
  /// In en, this message translates to:
  /// **'{student} came on {day}.'**
  String updateSimpleCameOn(String student, String day);

  /// No description provided for @updateSimpleLate.
  ///
  /// In en, this message translates to:
  /// **'{student} came late.'**
  String updateSimpleLate(String student);

  /// No description provided for @updateSimpleAbsent.
  ///
  /// In en, this message translates to:
  /// **'{student} missed the lesson.'**
  String updateSimpleAbsent(String student);

  /// No description provided for @updateSimpleRead.
  ///
  /// In en, this message translates to:
  /// **'Read {passage}.'**
  String updateSimpleRead(String passage);

  /// No description provided for @updateSimpleMistakes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No mistakes.} =1{1 mistake to go over.} other{{count} mistakes to go over.}}'**
  String updateSimpleMistakes(int count);

  /// No description provided for @updateSimpleNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {passage}.'**
  String updateSimpleNext(String passage);

  /// No description provided for @updateSimpleBy.
  ///
  /// In en, this message translates to:
  /// **'By {day}.'**
  String updateSimpleBy(String day);

  /// No description provided for @shellAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get shellAll;

  /// No description provided for @shellInviteHint.
  ///
  /// In en, this message translates to:
  /// **'Invite a family to get started.'**
  String get shellInviteHint;

  /// No description provided for @shellAllSent.
  ///
  /// In en, this message translates to:
  /// **'All sent'**
  String get shellAllSent;

  /// No description provided for @shellNothingSent.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet'**
  String get shellNothingSent;

  /// No description provided for @shellSentHint.
  ///
  /// In en, this message translates to:
  /// **'Approved updates will show here.'**
  String get shellSentHint;

  /// No description provided for @shellNoMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Try another name or filter.'**
  String get shellNoMatchHint;

  /// No description provided for @shellNoCalls.
  ///
  /// In en, this message translates to:
  /// **'No calls yet'**
  String get shellNoCalls;

  /// No description provided for @shellCallsHint.
  ///
  /// In en, this message translates to:
  /// **'Online lessons will show here.'**
  String get shellCallsHint;

  /// No description provided for @shellOtherDay.
  ///
  /// In en, this message translates to:
  /// **'Choose another day.'**
  String get shellOtherDay;

  /// No description provided for @shellNothingToGoOver.
  ///
  /// In en, this message translates to:
  /// **'Nothing to go over'**
  String get shellNothingToGoOver;

  /// No description provided for @shellGoOverHint.
  ///
  /// In en, this message translates to:
  /// **'Words from your lessons will show here.'**
  String get shellGoOverHint;

  /// No description provided for @shellNoLessonHint.
  ///
  /// In en, this message translates to:
  /// **'The teacher will set the next time.'**
  String get shellNoLessonHint;

  /// No description provided for @followTitle.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get followTitle;

  /// No description provided for @followOpen.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get followOpen;

  /// No description provided for @followPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String followPage(int page);

  /// No description provided for @followPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get followPreviousPage;

  /// No description provided for @followNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get followNextPage;

  /// No description provided for @followStart.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get followStart;

  /// No description provided for @followStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get followStop;

  /// No description provided for @followStartAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get followStartAgain;

  /// No description provided for @followConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get followConnecting;

  /// No description provided for @followReady.
  ///
  /// In en, this message translates to:
  /// **'Tap Start and read aloud.'**
  String get followReady;

  /// No description provided for @followListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get followListening;

  /// No description provided for @followMicrophoneOff.
  ///
  /// In en, this message translates to:
  /// **'Turn on the microphone for this app in Settings.'**
  String get followMicrophoneOff;

  /// No description provided for @followUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The reading helper is not available right now.'**
  String get followUnavailable;

  /// No description provided for @followNote.
  ///
  /// In en, this message translates to:
  /// **'Trial feature. Your voice goes to the reading server to find your place. It is not saved.'**
  String get followNote;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
    case 'ur': return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
