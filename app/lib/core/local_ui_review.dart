bool isReviewLoopback(Uri uri) =>
    (uri.scheme == 'http' || uri.scheme == 'https') &&
    uri.userInfo.isEmpty &&
    const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);

String reviewEmail(String role, {Uri? page}) => switch (role) {
  'teacher' => switch (page != null && isReviewLoopback(page)
      ? page.queryParameters['provider']
      : null) {
    'individual' => const String.fromEnvironment(
      'LOCAL_REVIEW_INDIVIDUAL_EMAIL',
    ),
    'madrasa' => const String.fromEnvironment('LOCAL_REVIEW_MADRASA_EMAIL'),
    _ => const String.fromEnvironment('LOCAL_REVIEW_TEACHER_EMAIL'),
  },
  'teacher2' => const String.fromEnvironment('LOCAL_REVIEW_TEACHER2_EMAIL'),
  'student' => const String.fromEnvironment('LOCAL_REVIEW_STUDENT_EMAIL'),
  'parent' => const String.fromEnvironment('LOCAL_REVIEW_PARENT_EMAIL'),
  _ => throw ArgumentError.value(role, 'role'),
};
