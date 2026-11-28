import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';

/// Signing out moves a shared phone to the family sign-in and child-code flow.
class ParentLock extends StatefulWidget {
  final Widget child;
  final String? freshlyAuthenticatedUser;
  const ParentLock({
    super.key,
    required this.child,
    this.freshlyAuthenticatedUser,
  });
  static void observeRole(BuildContext context, String id, bool parent) {
    final lock = context.findAncestorStateOfType<_ParentLockState>();
    if (lock != null && lock.db.auth.currentUser?.id == id) {
      lock.knownParent = parent;
    }
  }

  @override
  State<ParentLock> createState() => _ParentLockState();
}

class _ParentLockState extends State<ParentLock> with WidgetsBindingObserver {
  final db = Supabase.instance.client;
  final password = TextEditingController();
  StreamSubscription<AuthState>? listener;
  bool locked = false, failed = false, busy = false;
  bool? knownParent;
  String? identified;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initial = db.auth.currentUser?.id;
    if (initial != null) {
      locked = initial != widget.freshlyAuthenticatedUser;
      identify(initial, locked);
    }
    listener = db.auth.onAuthStateChange.listen((event) {
      final id = event.session?.user.id;
      if (id == null) {
        identified = null;
        knownParent = null;
        if (mounted) setState(() => locked = false);
      } else if (id != identified) {
        identify(id, event.event == AuthChangeEvent.initialSession);
      }
    });
  }

  Future<void> identify(String id, bool restored) async {
    identified = id;
    try {
      final row = await db
          .from('profiles')
          .select('role')
          .eq('id', id)
          .maybeSingle();
      if (!mounted || identified != id) return;
      knownParent = row?['role'] == 'parent';
      if (restored) setState(() => locked = knownParent == true);
    } catch (_) {
      if (mounted && restored) setState(() => locked = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden) &&
        db.auth.currentUser != null &&
        knownParent != false) {
      password.clear();
      setState(() => locked = true);
    }
  }

  @override
  void dispose() {
    listener?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    password.dispose();
    super.dispose();
  }

  Future<void> unlock() async {
    final email = db.auth.currentUser?.email;
    if (busy || email == null) return;
    setState(() => busy = true);
    try {
      await db.auth.signInWithPassword(email: email, password: password.text);
      password.clear();
      if (mounted) {
        setState(() {
          locked = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    if (!locked) return widget.child;
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.lock, size: 36),
                Text(l.unlockFamily, style: Theme.of(c).textTheme.titleLarge),
                const SizedBox(height: 18),
                TextField(
                  controller: password,
                  obscureText: true,
                  onSubmitted: (_) => unlock(),
                  decoration: InputDecoration(labelText: l.password),
                ),
                if (failed) Text(l.signInFailed),
                FilledButton(
                  onPressed: busy ? null : unlock,
                  child: Text(l.continueAction),
                ),
                TextButton(
                  onPressed: () => db.auth.signOut(),
                  child: Text(l.signOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
