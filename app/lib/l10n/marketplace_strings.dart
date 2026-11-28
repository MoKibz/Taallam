import 'package:flutter/widgets.dart';

/// English fallback until translations receive human review.
class MarketplaceStrings {
  const MarketplaceStrings();
  static MarketplaceStrings of(BuildContext context) {
    Localizations.localeOf(context);
    return const MarketplaceStrings();
  }

  String get title => 'Find a madrasa';
  String get requests => 'Requests';
  String get listing => 'Your listing';
  String get pupil => 'Choose a pupil';
  String get addPupil => 'Add a pupil';
  String get noPupils => 'Add a pupil to find a madrasa.';
  String get pupilName => 'Pupil name';
  String get track => 'Learning track';
  String get reading => 'Reading';
  String get hifz => 'Hifz';
  String get both => 'Reading and hifz';
  String get consent => 'I agree to these lesson safeguards';
  String get safeguards =>
      'Your child is heard but never seen. Only the teacher is on camera. You can listen to any lesson, see mistakes and notes, and stop lessons at any time. If recording is added, recordings are deleted after 48 hours.';
  String get create => 'Create pupil';
  String get leave => 'Manage enrolment';
  String get blocked =>
      'This pupil is enrolled. Request and confirm departure before finding another madrasa.';
  String get loadFailed => 'Could not load this information. Please try again.';
  String get actionFailed =>
      'Could not complete that action. Please try again.';
  String get retry => 'Try again';
  String get noSchools => 'No madrasas are listed yet.';
  String get monthly => 'per month';
  String get apply => 'Request a place';
  String get requested => 'Request sent';
  String get myRequests => 'Your requests';
  String get noRequests => 'No requests yet.';
  String get pending => 'Pending';
  String get accepted => 'Accepted';
  String get declined => 'Declined';
  String get cancelled => 'Cancelled';
  String get reviews => 'Reviews';
  String get noReviews => 'No reviews yet.';
  String get writeReview => 'Review your madrasa';
  String get reviewHelp =>
      'A verified parent can review a madrasa after their pupil attended a lesson.';
  String get rating => 'Rating';
  String get review => 'Your review';
  String get sendReview => 'Save review';
  String get reviewSaved => 'Review saved';
  String get reviewUnavailable =>
      'A verified email and an attended lesson are required to review this madrasa.';
  String get description => 'About your madrasa';
  String get rate => 'Monthly rate';
  String get currency => 'Currency code';
  String get published => 'Show in marketplace';
  String get save => 'Save';
  String get saved => 'Listing saved';
  String get invalidListing =>
      'Enter a description, a valid monthly rate and a three-letter currency code.';
  String get noStaff => 'Add a teacher before accepting a request.';
  String get chooseTeacher => 'Choose a teacher';
  String get accept => 'Accept';
  String get decline => 'Decline';
  String get cancel => 'Cancel';
}
