import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'onboarding.dart';
import '../core/theme.dart';
import '../quran/reader_screen.dart';
import '../l10n/app_localizations.dart';

class SignInScreen extends StatefulWidget {
  final bool family;
  const SignInScreen({super.key, required this.family});
  @override
  State<SignInScreen> createState() => _SignInState();
}

class _SignInState extends State<SignInScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false, failed = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool register = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (register) {
        final result = await Supabase.instance.client.auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
        if (result.session == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.confirmEmail)),
          );
        }
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.colors.accentSoft,
                        borderRadius: BorderRadius.circular(MadrasaRadius.card),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(MadrasaSpace.md),
                        child: Icon(
                          LucideIcons.bookOpen,
                          color: c.colors.accent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(l.title, style: Theme.of(c).textTheme.displaySmall),
                  Text(
                    widget.family ? l.family : l.workspace,
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 36),
                  TextField(
                    controller: email,
                    autofillHints: const [AutofillHints.username],
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: l.email),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: password,
                    autofillHints: const [AutofillHints.password],
                    obscureText: true,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(labelText: l.password),
                  ),
                  if (failed)
                    Text(
                      l.signInFailed,
                      style: TextStyle(color: Theme.of(c).colorScheme.error),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(l.signIn),
                  ),
                  TextButton(
                    onPressed: busy ? null : () => submit(register: true),
                    child: Text(l.createAccount),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReaderScreen()),
                    ),
                    child: Text(l.reader),
                  ),
                  if (widget.family)
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OnboardingForm(
                            mode: SetupMode.device,
                            family: true,
                          ),
                        ),
                      ),
                      child: Text(l.useDeviceCode),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
