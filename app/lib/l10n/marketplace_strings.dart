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
  String get loadFailed => 'Could not load this information. Please try again.';
  String get actionFailed =>
      'Could not complete that action. Please try again.';
  String get retry => 'Try again';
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
  String get writeReview => 'Review your teacher or madrasa';
  String get reviewHelp =>
      'A parent with a verified email can review a teacher or madrasa after their pupil attends a lesson.';
  String get rating => 'Rating';
  String get review => 'Your review';
  String get sendReview => 'Save review';
  String get reviewSaved => 'Review saved';
  String get reviewUnavailable =>
      'A verified email and an attended lesson are required to leave a review here.';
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

  // Directory filters, sorting and reviews.
  String get all => 'All';
  String get madrasas => 'Madrasas';
  String get teachers => 'Teachers';
  String get sortBy => 'Sort by';
  String get topRated => 'Top rated';
  String get mostReviewed => 'Most reviewed';
  String get lowestPrice => 'Lowest price';
  String get byName => 'Name';
  String get checked => 'Qualifications checked';
  String get noMatches => 'No profiles match these filters.';
  String get live => 'Live';
  String get fromParent => 'A parent';
  String get newReview => 'New review';
  String reviewCount(int n) => n == 1 ? '1 review' : '$n reviews';
  String ratingSummary(String average, int n) =>
      'Rated $average out of 5 from ${reviewCount(n)}';
  String profileCount(int n) => n == 1 ? '1 profile' : '$n profiles';
  String ago(DateTime then) {
    final days = DateTime.now().difference(then).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    if (days < 35) {
      final weeks = days ~/ 7;
      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    }
    final months = days ~/ 30;
    return months <= 1 ? '1 month ago' : '$months months ago';
  }
}
