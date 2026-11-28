import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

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
    Locale('en')
  ];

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
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
