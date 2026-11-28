import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/family_signup_strings.dart';
import 'invitation_link.dart';

typedef SignupRpc =
    Future<dynamic> Function(String name, Map<String, dynamic> params);

enum _Failure { temporary, unavailable, stale }

class FamilySignup extends StatefulWidget {
  const FamilySignup({
    super.key,
    required this.rpc,
    required this.onComplete,
    required this.onSignOut,
    this.initialCode = '',
    this.onRegister,
  });
  final SignupRpc rpc;
  final String initialCode;
  final VoidCallback onComplete;
  final Future<void> Function() onSignOut;
  final VoidCallback? onRegister;

  @override
  State<FamilySignup> createState() => _FamilySignupState();
}

class _FamilySignupState extends State<FamilySignup> {
  final code = TextEditingController();
  final pupil = TextEditingController();
  final guardian = TextEditingController();
  final phone = TextEditingController();
  String? draftId;
  int version = 0;
  String language = 'en', track = '';
  bool busy = false,
      completed = false,
      consent = false,
      dirty = false,
      saved = false;
  _Failure? failure;

  @override
  void initState() {
    super.initState();
    code.text = widget.initialCode;
    open();
  }

  @override
  void dispose() {
    for (final field in [code, pupil, guardian, phone]) {
      field.dispose();
    }
    super.dispose();
  }

  void clearForm() {
    draftId = null;
    pupil.clear();
    guardian.clear();
    phone.clear();
    consent = false;
    saved = false;
    dirty = false;
  }

  void apply(Map<String, dynamic> data, {required bool replaceFields}) {
    switch (data['status']) {
      case 'completed':
        clearForm();
        code.clear();
        completed = true;
      case 'none':
        clearForm();
      case 'draft':
        draftId = data['draft_id'] as String;
        version = data['version'] as int;
        track = data['track'] as String;
        if (replaceFields) {
          pupil.text = data['student_name'] as String? ?? '';
          guardian.text = data['guardian_name'] as String? ?? '';
          phone.text = data['guardian_phone'] as String? ?? '';
          language = data['language'] as String? ?? 'en';
          consent = false;
        }
        dirty = false;
      default:
        throw StateError('Unexpected family signup status');
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
      saved = false;
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      failure = switch (e) {
        PostgrestException(message: 'Draft changed; reopen it') =>
          _Failure.stale,
        PostgrestException(message: 'Invitation unavailable') =>
          _Failure.unavailable,
        _ => _Failure.temporary,
      };
      if (failure == _Failure.unavailable) clearForm();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open() => run(() async {
    final token = invitationCode(code.text);
    final data = await widget.rpc('family_signup_open', {
      if (token.isNotEmpty) 'p_code': token,
    });
    if (mounted) apply(data as Map<String, dynamic>, replaceFields: true);
  });

  Future<void> submit({required bool finish}) => run(() async {
    if (dirty) {
      final data = await widget.rpc('family_signup_save', {
        'p_draft': draftId,
        'p_version': version,
        'p_student_name': pupil.text.trim(),
        'p_guardian_name': guardian.text.trim(),
        'p_guardian_phone': phone.text.trim(),
        'p_language': language,
      });
      if (!mounted) return;
      apply(data as Map<String, dynamic>, replaceFields: false);
    }
    if (completed) return;
    if (finish) {
      final data = await widget.rpc('family_signup_finish', {
        'p_draft': draftId,
        'p_version': version,
        'p_consent': consent,
      });
      if (mounted) apply(data as Map<String, dynamic>, replaceFields: false);
    } else {
      saved = true;
    }
  });

  void changed() => setState(() {
    dirty = true;
    saved = false;
    if (failure == _Failure.temporary) failure = null;
  });

  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    final labels = FamilySignupStrings(Localizations.localeOf(c));
    final editable = !busy && failure != _Failure.stale;
    Widget field(
      TextEditingController controller,
      String label, {
      TextInputType? keyboard,
      int? limit,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: MadrasaSpace.md),
      child: TextField(
        controller: controller,
        enabled: editable,
        onChanged: (_) => changed(),
        keyboardType: keyboard,
        maxLength: limit,
        decoration: InputDecoration(labelText: label, counterText: ''),
      ),
    );
    final preferred = lookupAppLocalizations(Locale(language));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(MadrasaSpace.xl),
              children: [
                ScreenHeader(
                  title: l.acceptInvite,
                  back: Navigator.canPop(c),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: MadrasaSpace.lg),
                if (completed) ...[
                  EmptyState(icon: LucideIcons.circleCheck, title: labels.done),
                  FilledButton(
                    onPressed: widget.onComplete,
                    child: Text(l.continueAction),
                  ),
                ] else ...[
                  if (busy) const LinearProgressIndicator(),
                  if (draftId != null) ...[
                    field(pupil, l.pupilName, limit: 200),
                    Text(
                      '${l.track} · ${switch (track) {
                        'hifz' => l.hifz,
                        'both' => l.both,
                        _ => l.reading,
                      }}',
                    ),
                    const SizedBox(height: MadrasaSpace.lg),
                    field(guardian, labels.guardianName, limit: 200),
                    field(
                      phone,
                      labels.phone,
                      keyboard: TextInputType.phone,
                      limit: 40,
                    ),
                    DropdownButtonFormField<String>(
                      key: ValueKey((draftId, language)),
                      initialValue: language,
                      decoration: InputDecoration(labelText: l.language),
                      items: [
                        for (final entry in [
                          ('en', l.familyEnglish),
                          ('ur', l.familyUrdu),
                          ('ar', l.familyArabic),
                        ])
                          DropdownMenuItem(
                            value: entry.$1,
                            child: Text(entry.$2),
                          ),
                      ],
                      onChanged: !editable
                          ? null
                          : (v) {
                              language = v!;
                              consent = false;
                              changed();
                            },
                    ),
                    const SizedBox(height: MadrasaSpace.md),
                    OutlinedButton(
                      onPressed: editable && dirty
                          ? () => submit(finish: false)
                          : null,
                      child: Text(labels.saveProgress),
                    ),
                    if (saved)
                      Semantics(liveRegion: true, child: Text(labels.saved)),
                    const SizedBox(height: MadrasaSpace.lg),
                    Directionality(
                      textDirection: language == 'en'
                          ? TextDirection.ltr
                          : TextDirection.rtl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(preferred.consentBody),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(preferred.consentAccept),
                            value: consent,
                            onChanged: editable
                                ? (v) => setState(() => consent = v ?? false)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed:
                          editable &&
                              consent &&
                              pupil.text.trim().isNotEmpty &&
                              guardian.text.trim().isNotEmpty
                          ? () => submit(finish: true)
                          : null,
                      child: Text(labels.finish),
                    ),
                  ] else if (!busy) ...[
                    TextField(
                      controller: code,
                      decoration: InputDecoration(labelText: l.inviteCode),
                      autocorrect: false,
                      onSubmitted: (_) => open(),
                    ),
                    const SizedBox(height: MadrasaSpace.md),
                    FilledButton(
                      onPressed: open,
                      child: Text(l.continueAction),
                    ),
                    if (widget.onRegister != null)
                      TextButton(
                        onPressed: widget.onRegister,
                        child: Text(l.joinFamily),
                      ),
                  ],
                  if (failure != null) ...[
                    const SizedBox(height: MadrasaSpace.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(switch (failure!) {
                        _Failure.unavailable => labels.unavailable,
                        _Failure.stale => labels.conflict,
                        _Failure.temporary => l.failedAction,
                      }),
                    ),
                    if (failure == _Failure.stale)
                      TextButton(onPressed: open, child: Text(labels.reopen)),
                    if (failure == _Failure.unavailable)
                      TextButton(
                        onPressed: () => run(widget.onSignOut),
                        child: Text(l.signOut),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
