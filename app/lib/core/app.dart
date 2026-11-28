import 'invitation/native_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import '../auth/parent_lock.dart';
import '../lesson/teacher_lesson_host.dart';
import 'theme.dart';

Future<void> launchMadrasa({required bool family, String? demoTicket}) async {
  WidgetsFlutterBinding.ensureInitialized();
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
  String? freshlyAuthenticatedUser;
  Widget buildHome() {
    final router = makeRouter(family);
    return ProviderScope(
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: madrasaTheme(),
        darkTheme: madrasaTheme(Brightness.dark),
        routerConfig: router,
        builder: (context, child) => family
            ? ParentLock(
                freshlyAuthenticatedUser: freshlyAuthenticatedUser,
                child: child!,
              )
            : TeacherLessonHost(child: child!),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        onGenerateTitle: (c) => AppLocalizations.of(c)!.title,
      ),
    );
  }

  Future<void>? connection;
  Widget? home;
  Future<Widget> open() async {
    if (demoTicket != null) {
      // Drop the previous role before the SDK tries to restore it on startup.
      final storage = SharedPreferencesLocalStorage(
        persistSessionKey:
            'sb-${Uri.parse(url).host.split(".").first}-auth-token',
      );
      await storage.initialize();
      await storage.removePersistedSession();
    }
    await (connection ??= Supabase.initialize(url: url, publishableKey: key)
        .then<void>((_) {})
        .catchError((Object error) {
          connection = null;
          throw error;
        }));
    if (demoTicket != null) {
      final result = await Supabase.instance.client.auth.setSession(demoTicket);
      freshlyAuthenticatedUser = result.user?.id;
      if (freshlyAuthenticatedUser == null) {
        throw StateError('Missing demo session');
      }
    }
    return home ??= buildHome();
  }

  if (nativeInvitationSupported &&
      const bool.fromEnvironment('DEMO_INVITATION')) {
    runApp(NativeDemoGate(origin: Uri.parse(url), open: open));
  } else {
    runApp(await open());
  }
}
