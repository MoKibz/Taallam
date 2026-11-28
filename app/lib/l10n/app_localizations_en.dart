// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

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
}
