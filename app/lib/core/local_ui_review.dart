bool isReviewLoopback(Uri uri) =>
    (uri.scheme == 'http' || uri.scheme == 'https') &&
    uri.userInfo.isEmpty &&
    const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);

String reviewEmail(String role) => switch (role) {
  'teacher' => const String.fromEnvironment('LOCAL_REVIEW_TEACHER_EMAIL'),
  'student' => const String.fromEnvironment('LOCAL_REVIEW_STUDENT_EMAIL'),
  'parent' => const String.fromEnvironment('LOCAL_REVIEW_PARENT_EMAIL'),
  _ => throw ArgumentError.value(role, 'role'),
};
