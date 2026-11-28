import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/sign_in_screen.dart';
import '../auth/invitation_link.dart';
import '../auth/onboarding.dart';
import '../auth/role_home_redirect.dart';

GoRouter makeRouter(bool family, {String? initialRoute}) {
  final auth = Supabase.instance.client.auth;
  final refresh = ValueNotifier(0);
  auth.onAuthStateChange.listen((_) => refresh.value++);
  return GoRouter(
    initialLocation: initialRoute,
    overridePlatformDefaultLocation: initialRoute != null,
    refreshListenable: refresh,
    redirect: (context, state) =>
        authRedirect(state.uri, signedIn: auth.currentSession != null),
    routes: [
      GoRoute(
        path: '/invite/:code',
        builder: (c, s) => OnboardingForm(
          mode: SetupMode.invitation,
          family: family,
          initialCode: s.pathParameters['code']!,
          onComplete: () => c.go('/'),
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
