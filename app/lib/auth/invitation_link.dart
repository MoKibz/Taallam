// Browser clients use Flutter's hash router. The outer URL selects the app
// and keeps the installation's mount path, including hosted /app/ deployments.
String invitationLink(String code, {required bool staff, Uri? webPage}) {
  if (webPage == null) {
    return "${staff ? 'madrasateacher' : 'madrasafamily'}:///invite/$code";
  }
  if (!staff &&
      webPage.scheme == 'https' &&
      webPage.host == 'madrasa.khubaib.me') {
    return Uri.https(
      webPage.host,
      '/family/',
    ).replace(fragment: '/invite/$code').toString();
  }
  return webPage
      .replace(
        queryParameters: {'view': staff ? 'teacher' : 'family'},
        fragment: '/invite/$code',
      )
      .toString();
}

final _codePattern = RegExp(r'^[0-9a-f]{32}$');

String? initialInvitationRoute(String entryUrl) {
  final uri = Uri.tryParse(entryUrl);
  if (uri == null) return null;
  final route = uri.hasFragment ? Uri.tryParse(uri.fragment) : uri;
  if (route == null) return null;
  final parts = route.pathSegments;
  if (parts.length == 2 &&
      parts.first == 'invite' &&
      _codePattern.hasMatch(parts.last)) {
    return '/invite/${parts.last}';
  }
  if (route.path == '/signin') {
    final code = route.queryParameters['invite'];
    if (code != null && _codePattern.hasMatch(code)) {
      return '/signin?invite=$code';
    }
  }
  return null;
}

String invitationCode(String input) {
  final raw = input.trim();
  final uri = Uri.tryParse(raw);
  if (uri == null) return raw;
  final path = uri.hasFragment ? Uri.tryParse(uri.fragment) : uri;
  final parts = path?.pathSegments;
  if (parts != null && parts.length == 2 && parts.first == 'invite') {
    return parts.last;
  }
  return raw;
}

// Keeping the code in the sign-in route also preserves the invitation when the
// guardian reloads the app while verifying their email.
String? authRedirect(Uri route, {required bool signedIn}) {
  final path = route.pathSegments;
  if (!signedIn) {
    if (route.path == '/signin') return null;
    if (path.length == 2 &&
        path.first == 'invite' &&
        _codePattern.hasMatch(path.last)) {
      return '/signin?invite=${path.last}';
    }
    return '/signin';
  }
  if (route.path == '/signin') {
    final code = route.queryParameters['invite'];
    return code != null && _codePattern.hasMatch(code) ? '/invite/$code' : '/';
  }
  return null;
}
