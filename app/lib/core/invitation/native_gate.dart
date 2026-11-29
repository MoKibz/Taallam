import '../../quran/reader_marker_colors.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../quran/reader_screen.dart';
import '../theme.dart';
import '../appearance.dart';
import 'session_stub.dart' if (dart.library.io) 'session_io.dart';
export 'session_stub.dart'
    if (dart.library.io) 'session_io.dart'
    show nativeInvitationSupported, redeemDemoRole;

class NativeDemoGate extends StatefulWidget {
  const NativeDemoGate({
    super.key,
    required this.origin,
    required this.open,
    required this.signedOut,
    this.restore = restoreInvitation,
    this.localReview = false,
  });
  final Uri origin;
  final Future<Widget> Function(String role) open;
  final Stream<void> Function() signedOut;
  final Future<Duration?> Function(Uri) restore;
  final bool localReview;
  @override
  State<NativeDemoGate> createState() => _NativeDemoGateState();
}

class _NativeDemoGateState extends State<NativeDemoGate> {
  final code = TextEditingController();
  Widget? application;
  bool invited = false, busy = false, error = false;
  String? openingRole;
  StreamSubscription<void>? accountChanges;
  Timer? expiry;
  @override
  void initState() {
    super.initState();
    invited = widget.localReview;
    if (!invited) restore();
  }

  Future<void> restore() async {
    try {
      final remaining = await widget.restore(widget.origin);
      if (mounted &&
          !busy &&
          !invited &&
          remaining != null &&
          remaining > Duration.zero) {
        allow(remaining);
      }
    } catch (_) {
      // A fresh invitation can still be entered if local storage is unavailable.
    }
  }

  void allow(Duration ttl) {
    setState(() => invited = true);
    expiry?.cancel();
    expiry = Timer(ttl, () {
      // The server continues to enforce the expiry. Let an open workspace
      // finish displaying its current screen; the next role needs a new invite.
      if (mounted) setState(() => invited = false);
    });
  }

  void requestInvitation() {
    if (!mounted) return;
    setState(() {
      application = null;
      invited = false;
      error = false;
    });
  }

  Future<void> enter() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = false;
    });
    try {
      final ttl = await redeemInvitation(widget.origin, code.text.trim());
      if (!mounted) return;
      code.clear();
      allow(ttl);
    } catch (_) {
      if (mounted) setState(() => error = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openRole(String role) async {
    if (busy || !invited) return;
    setState(() {
      busy = true;
      openingRole = role;
      error = false;
    });
    try {
      final app = await widget.open(role);
      if (!mounted || !invited) return;
      accountChanges ??= widget.signedOut().listen((_) {
        if (mounted) setState(() => application = null);
      });
      setState(() => application = app);
    } on DemoInvitationExpired {
      requestInvitation();
    } catch (_) {
      if (mounted && invited) setState(() => error = true);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          openingRole = null;
        });
      }
    }
  }

  @override
  void dispose() {
    expiry?.cancel();
    accountChanges?.cancel();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      application ??
      ValueListenableBuilder<bool>(
        valueListenable: beigeAppearance,
        builder: (_, beige, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: madrasaTheme(Brightness.light, beige),
          themeMode: beige ? ThemeMode.light : ThemeMode.system,
          darkTheme: madrasaTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => ReaderMarkerColors(child: child!),
          home: Builder(
            builder: (c) {
              final l = AppLocalizations.of(c)!;
              return Scaffold(
                body: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            invited ? l.demoChooseAccount : l.title,
                            style: Theme.of(c).textTheme.displaySmall,
                          ),
                          const SizedBox(height: 16),
                          if (invited) ...[
                            for (final item in [
                              ('teacher', l.teacher, LucideIcons.graduationCap),
                              if (widget.localReview &&
                                  const String.fromEnvironment(
                                    'LOCAL_REVIEW_TEACHER2_EMAIL',
                                  ).isNotEmpty)
                                (
                                  'teacher2',
                                  '${l.teacher} 2',
                                  LucideIcons.graduationCap,
                                ),
                              ('student', l.student, LucideIcons.bookOpen),
                              ('parent', l.parent, LucideIcons.usersRound),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => openRole(item.$1),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(64),
                                    backgroundColor: c.colors.surface,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(item.$3),
                                      const SizedBox(width: 16),
                                      Expanded(child: Text(item.$2)),
                                      if (openingRole == item.$1)
                                        const SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      else
                                        const Icon(LucideIcons.arrowRightDir),
                                    ],
                                  ),
                                ),
                              ),
                            if (error) Text(l.demoRoleError),
                          ] else ...[
                            Text(l.demoInvitation),
                            const SizedBox(height: 16),
                            TextField(
                              controller: code,
                              obscureText: true,
                              decoration: InputDecoration(
                                labelText: l.inviteCode,
                              ),
                              onSubmitted: (_) => enter(),
                            ),
                            if (error) Text(l.demoInviteError),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: busy ? null : enter,
                              child: Text(l.continueAction),
                            ),
                          ],
                          TextButton.icon(
                            onPressed: () => Navigator.of(c).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ReaderScreen(),
                              ),
                            ),
                            icon: const Icon(LucideIcons.bookOpen),
                            label: Text(l.readOnly),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
