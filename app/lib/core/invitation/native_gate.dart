import 'dart:async';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../quran/reader_screen.dart';
import '../theme.dart';
import 'session_stub.dart' if (dart.library.io) 'session_io.dart';
export 'session_stub.dart'
    if (dart.library.io) 'session_io.dart'
    show nativeInvitationSupported;

class NativeDemoGate extends StatefulWidget {
  const NativeDemoGate({super.key, required this.origin, required this.open});
  final Uri origin;
  final Future<Widget> Function() open;
  @override
  State<NativeDemoGate> createState() => _NativeDemoGateState();
}

class _NativeDemoGateState extends State<NativeDemoGate> {
  final code = TextEditingController();
  Widget? application;
  bool busy = false, error = false;
  Timer? expiry;
  Future<void> enter() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = false;
    });
    try {
      final ttl = await redeemInvitation(widget.origin, code.text.trim());
      final app = await widget.open();
      if (!mounted) return;
      code.clear();
      setState(() => application = app);
      expiry?.cancel();
      expiry = Timer(ttl, () {
        if (mounted) setState(() => application = null);
      });
    } catch (_) {
      if (mounted) setState(() => error = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    expiry?.cancel();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      application ??
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: madrasaTheme(),
        darkTheme: madrasaTheme(Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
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
                          l.title,
                          style: Theme.of(c).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 16),
                        Text(l.demoInvitation),
                        const SizedBox(height: 16),
                        TextField(
                          controller: code,
                          obscureText: true,
                          decoration: InputDecoration(labelText: l.inviteCode),
                          onSubmitted: (_) => enter(),
                        ),
                        if (error) Text(l.demoInviteError),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: busy ? null : enter,
                          child: Text(l.continueAction),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.of(c).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ReaderScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.menu_book_outlined),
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
      );
}
