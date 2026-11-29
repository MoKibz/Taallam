import '../quran/reader_marker_colors.dart';
import 'invitation/native_gate.dart';
import 'local_ui_review.dart';
import 'appearance.dart';
import 'review_broadcast_stub.dart'
    if (dart.library.js_interop) 'review_broadcast_web.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import '../auth/parent_lock.dart';
import '../auth/invitation_link.dart';
import 'package:go_router/go_router.dart';
import '../lesson/teacher_lesson_host.dart';
import 'theme.dart';

Future<void> launchMadrasa({required bool family, String? demoTicket}) async {
  final launchBinding = WidgetsFlutterBinding.ensureInitialized();
  await loadAppearance();
  // The demo account chooser mounts its own Navigator before the real router.
  // Capture the inbound link before that temporary navigator resets the URL.
  var pendingInvite = initialInvitationRoute(
    kIsWeb
        ? Uri.base.toString()
        : launchBinding.platformDispatcher.defaultRouteName,
  );
  final familyEntry = family;
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  if (url.isEmpty || key.isEmpty) {
    runApp(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(child: Text(AppLocalizations.of(c)!.missingConfig)),
          ),
        ),
      ),
    );
    return;
  }
  const localReview = kDebugMode && bool.fromEnvironment('LOCAL_UI_REVIEW');
  final origin = Uri.parse(url);
  if (localReview) {
    if (!isReviewLoopback(origin) || (kIsWeb && !isReviewLoopback(Uri.base))) {
      throw StateError('Local review requires a loopback address');
    }
    isolateReviewAuth('sb-${origin.host.split('.').first}-auth-token');
  }
  final routers = <bool, GoRouter>{};
  Widget buildHome(
    bool family,
    String? freshlyAuthenticatedUser, {
    String? selectedRole,
  }) {
    final acceptsLink = family == familyEntry && selectedRole != 'student';
    final initialRoute = acceptsLink ? pendingInvite : null;
    final router = routers.putIfAbsent(
      family,
      () => makeRouter(family, initialRoute: initialRoute),
    );
    if (initialRoute != null) {
      pendingInvite = null;
      router.go(initialRoute);
    }
    return ProviderScope(
      child: ValueListenableBuilder<bool>(
        valueListenable: beigeAppearance,
        builder: (_, beige, _) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: madrasaTheme(Brightness.light, beige),
          themeMode: beige ? ThemeMode.light : ThemeMode.system,
          darkTheme: madrasaTheme(Brightness.dark),
          routerConfig: router,
          builder: (context, child) => ReaderMarkerColors(
            child: family
                ? (localReview
                      ? child!
                      : ParentLock(
                          freshlyAuthenticatedUser: freshlyAuthenticatedUser,
                          child: child!,
                        ))
                : TeacherLessonHost(child: child!),
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateTitle: (c) => AppLocalizations.of(c)!.title,
        ),
      ),
    );
  }

  Future<void>? connection;
  Future<void> connect() => connection ??=
      Supabase.initialize(
        url: url,
        publishableKey: key,
        authOptions: const FlutterAuthClientOptions(
          persistSession: !localReview,
          detectSessionInUri: !localReview,
        ),
      ).then<void>((_) {}).catchError((Object error) {
        connection = null;
        throw error;
      });

  Future<Widget> open(
    bool family,
    String? ticket, {
    String? selectedRole,
  }) async {
    if (ticket != null && connection == null) {
      // Drop the previous role before the SDK tries to restore it on startup.
      final storage = SharedPreferencesLocalStorage(
        persistSessionKey: 'sb-${origin.host.split(".").first}-auth-token',
      );
      await storage.initialize();
      await storage.removePersistedSession();
    }
    await connect();
    String? freshlyAuthenticatedUser;
    if (ticket != null) {
      final result = await Supabase.instance.client.auth.setSession(ticket);
      freshlyAuthenticatedUser = result.user?.id;
      if (freshlyAuthenticatedUser == null) {
        throw StateError('Missing demo session');
      }
    }
    return buildHome(
      family,
      freshlyAuthenticatedUser,
      selectedRole: selectedRole,
    );
  }

  if (localReview ||
      (nativeInvitationSupported &&
          const bool.fromEnvironment('DEMO_INVITATION'))) {
    runApp(
      NativeDemoGate(
        origin: origin,
        localReview: localReview,
        open: (role) async {
          if (localReview) {
            final email = reviewEmail(role, page: kIsWeb ? Uri.base : null);
            const password = String.fromEnvironment('LOCAL_REVIEW_PASSWORD');
            if (email.isEmpty || password.isEmpty) {
              throw StateError('Local review credentials required');
            }
            await connect();
            final response = await Supabase.instance.client.auth
                .signInWithPassword(email: email, password: password);
            final user = response.user;
            if (user == null) throw StateError('Missing review session');
            return buildHome(
              role == 'student' || role == 'parent',
              user.id,
              selectedRole: role,
            );
          }
          final ticket = await redeemDemoRole(origin, role);
          return open(role != 'teacher', ticket, selectedRole: role);
        },
        signedOut: () => Supabase.instance.client.auth.onAuthStateChange
            .where((event) => event.event == AuthChangeEvent.signedOut)
            .map((_) {}),
      ),
    );
  } else {
    runApp(await open(family, demoTicket));
  }
}
