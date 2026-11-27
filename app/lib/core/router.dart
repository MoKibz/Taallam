import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/sign_in_screen.dart';
import '../auth/onboarding.dart';
import '../auth/role_home_redirect.dart';

GoRouter makeRouter(bool family) {
  final auth = Supabase.instance.client.auth;
  final refresh = ValueNotifier(0);
  auth.onAuthStateChange.listen((_) => refresh.value++);
  String? pendingCode;
  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final code = state.pathParameters['code'];
      if (code != null && RegExp(r'^[0-9a-f]{32}$').hasMatch(code)) {
        pendingCode = code;
      }
      if (auth.currentSession == null) {
        return state.matchedLocation == '/signin' ? null : '/signin';
      }
      if (state.matchedLocation == '/signin') {
        final next = pendingCode;
        pendingCode = null;
        return next == null ? '/' : '/invite/$next';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/invite/:code',
        builder: (c, s) => OnboardingForm(
          mode: SetupMode.invitation,
          family: family,
          initialCode: s.pathParameters['code']!,
          onComplete: () {
            pendingCode = null;
            c.go('/');
          },
        ),
      ),
      GoRoute(
        path: '/signin',
        builder: (c, s) => SignInScreen(family: family),
      ),
      GoRoute(
        path: '/',
        builder: (c, s) => RoleHome(family: family),
      ),
    ],
  );
}
