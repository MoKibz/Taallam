import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/sign_in_screen.dart';
import '../auth/role_home_redirect.dart';

GoRouter makeRouter(bool family) {
  final auth = Supabase.instance.client.auth;
  final refresh = ValueNotifier(0);
  auth.onAuthStateChange.listen((_) => refresh.value++);
  return GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      if (auth.currentSession == null) {
        return state.matchedLocation == '/signin' ? null : '/signin';
      }
      return state.matchedLocation == '/signin' ? '/' : null;
    },
    routes: [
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
