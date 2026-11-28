import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'family_signup.dart';
import 'invitation_link.dart';

enum SetupMode { provider, invitation, pupil, staff, device }

Future<void> showShareCode(
  BuildContext c,
  String code, {
  bool device = false,
  bool staff = false,
}) async {
  final l = AppLocalizations.of(c)!;
  const api = String.fromEnvironment('SUPABASE_URL');
  final webPage = kIsWeb
      ? Uri.base
      : Uri.tryParse(api)?.host == 'madrasa.khubaib.me'
      ? Uri.https('madrasa.khubaib.me', '/app/')
      : null;
  final share = device
      ? code
      : invitationLink(code, staff: staff, webPage: webPage);
  await showDialog<void>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(device ? l.deviceCode : l.inviteCode),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(device ? l.deviceInstructions : l.inviteInstructions),
          const SizedBox(height: 16),
          SelectableText(code),
          if (!device) SelectableText(share),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: share)),
          child: Text(l.copy),
        ),
        FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
      ],
    ),
  );
}

class OnboardingForm extends StatefulWidget {
  final SetupMode mode;
  final SupabaseClient? client;
  final bool family;
  final String initialCode;
  final VoidCallback? onComplete;
  const OnboardingForm({
    super.key,
    required this.mode,
    this.client,
    this.family = false,
    this.initialCode = '',
    this.onComplete,
  });
  @override
  State<OnboardingForm> createState() => _FormState();
}

class _FormState extends State<OnboardingForm> {
  final name = TextEditingController(),
      org = TextEditingController(),
      country = TextEditingController(text: 'GB'),
      email = TextEditingController(),
      code = TextEditingController();
  @override
  void initState() {
    super.initState();
    code.text = widget.initialCode;
  }

  late final db = widget.client ?? Supabase.instance.client;
  bool createFamily = false,
      individual = false,
      invite = false,
      busy = false,
      failed = false;
  String language = 'en', track = 'reading';
  String? teacher;
  late final staff = widget.mode == SetupMode.pupil
      ? db.rpc('teaching_staff').then((value) {
          final rows = value as List;
          final self = db.auth.currentUser?.id;
          if (!mounted) return rows;
          setState(() {
            teacher =
                rows.where((r) => r['id'] == self).firstOrNull?['id']
                    as String? ??
                (rows.length == 1 ? rows.single['id'] as String : null);
          });
          return rows;
        })
      : null;
  @override
  void dispose() {
    for (final t in [name, org, country, email, code]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final mode = widget.mode == SetupMode.provider && invite
          ? SetupMode.invitation
          : widget.mode;
      switch (mode) {
        case SetupMode.provider:
          await db.rpc(
            'create_provider',
            params: {
              'p_name': name.text.trim(),
              'p_org': org.text.trim(),
              'p_country': country.text.trim().toUpperCase(),
              'p_individual': individual,
            },
          );
        case SetupMode.invitation:
          if (createFamily) {
            await db.rpc(
              'register_parent',
              params: {'p_name': name.text.trim(), 'p_language': language},
            );
            break;
          }
          await db.rpc(
            'accept_invitation',
            params: {
              'p_code': invitationCode(code.text),
              'p_name': name.text.trim(),
              'p_language': language,
              'p_consent':
                  false, // The legacy form now accepts only staff links.
            },
          );
        case SetupMode.staff:
        case SetupMode.pupil:
          final result = mode == SetupMode.staff
              ? await db.rpc(
                  'invite_staff',
                  params: {'p_email': email.text.trim()},
                )
              : await db.rpc(
                  'invite_pupil',
                  params: {
                    'p_email': email.text.trim(),
                    'p_name': name.text.trim(),
                    'p_track': track,
                    'p_teacher': teacher,
                  },
                );
          if (mounted) {
            await showShareCode(
              context,
              result as String,
              staff: mode == SetupMode.staff,
            );
          }
        case SetupMode.device:
          final result = await db.functions.invoke(
            'child-login',
            body: {'code': code.text.trim()},
          );
          await db.auth.verifyOTP(
            tokenHash: result.data['token_hash'] as String,
            type: OtpType.magiclink,
          );
      }
      if (!mounted) return;
      if (widget.onComplete != null) {
        widget.onComplete!();
      } else {
        Navigator.maybePop(context);
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mode = widget.mode == SetupMode.provider && invite
        ? SetupMode.invitation
        : widget.mode;
    if (mode == SetupMode.invitation && widget.family && !createFamily) {
      return FamilySignup(
        key: ValueKey((widget.initialCode, db.auth.currentUser?.id)),
        initialCode: widget.initialCode,
        rpc: (name, params) => db.rpc(name, params: params),
        onComplete: widget.onComplete ?? () => Navigator.maybePop(context),
        onSignOut: () => db.auth.signOut(),
        onRegister: widget.onComplete != null && widget.initialCode.isEmpty
            ? () => setState(() => createFamily = true)
            : null,
      );
    }
    Widget field(TextEditingController ctl, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctl,
        onChanged: mode == SetupMode.pupil ? (_) => setState(() {}) : null,
        keyboardType: ctl == email
            ? TextInputType.emailAddress
            : TextInputType.text,
        decoration: InputDecoration(labelText: label),
      ),
    );
    final title = switch (mode) {
      SetupMode.provider => l.createMadrasa,
      SetupMode.invitation => l.acceptInvite,
      SetupMode.pupil => l.invitePupil,
      SetupMode.staff => l.inviteStaff,
      SetupMode.device => l.useDeviceCode,
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (widget.mode == SetupMode.provider)
                SwitchListTile(
                  title: Text(l.acceptInvite),
                  value: invite,
                  onChanged: (v) => setState(() => invite = v),
                ),
              if (widget.family &&
                  widget.onComplete != null &&
                  mode == SetupMode.invitation)
                SwitchListTile(
                  title: Text(l.joinFamily),
                  value: createFamily,
                  onChanged: (v) => setState(() => createFamily = v),
                ),
              if ((mode == SetupMode.invitation && !createFamily) ||
                  mode == SetupMode.device)
                field(
                  code,
                  mode == SetupMode.device ? l.deviceCode : l.inviteCode,
                ),
              if ([
                SetupMode.provider,
                SetupMode.invitation,
                SetupMode.pupil,
              ].contains(mode))
                field(name, mode == SetupMode.pupil ? l.pupilName : l.fullName),
              if (mode == SetupMode.provider) ...[
                SwitchListTile(
                  title: Text(l.individualTeacher),
                  value: individual,
                  onChanged: (v) => setState(() => individual = v),
                ),
                field(org, l.orgName),
                field(country, l.country),
              ],
              if (mode == SetupMode.staff || mode == SetupMode.pupil)
                field(
                  email,
                  mode == SetupMode.pupil ? l.guardianEmail : l.email,
                ),
              if (mode == SetupMode.pupil) ...[
                DropdownButtonFormField(
                  initialValue: track,
                  decoration: InputDecoration(labelText: l.track),
                  items: [
                    for (final v in StudentTrack.values)
                      DropdownMenuItem(
                        value: v.name,
                        child: Text(switch (v) {
                          StudentTrack.reading => l.reading,
                          StudentTrack.hifz => l.hifz,
                          StudentTrack.both => l.both,
                        }),
                      ),
                  ],
                  onChanged: (v) => setState(() => track = v!),
                ),
                const SizedBox(height: 12),
                FutureBuilder(
                  future: staff,
                  builder: (c, s) {
                    if (s.hasError) return Text(l.failedAction);
                    if (!s.hasData) return const LinearProgressIndicator();
                    final rows = s.data as List;
                    return DropdownButtonFormField(
                      initialValue: teacher,
                      decoration: InputDecoration(labelText: l.selectTeacher),
                      items: [
                        for (final row in rows)
                          DropdownMenuItem(
                            value: row['id'] as String,
                            child: Text(row['full_name']),
                          ),
                      ],
                      onChanged: (v) => setState(() => teacher = v),
                    );
                  },
                ),
              ],
              if (mode == SetupMode.invitation && widget.family) ...[
                DropdownButtonFormField(
                  initialValue: language,
                  decoration: InputDecoration(labelText: l.language),
                  items: [
                    for (final v in ['en', 'ur', 'ar'])
                      DropdownMenuItem(value: v, child: Text(v)),
                  ],
                  onChanged: (v) => setState(() => language = v!),
                ),
                const SizedBox(height: 12),
              ],
              if (failed) Text(l.failedAction),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    busy ||
                        (mode == SetupMode.pupil &&
                            (teacher == null ||
                                name.text.trim().isEmpty ||
                                !RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(email.text.trim())))
                    ? null
                    : submit,
                child: Text(l.continueAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
