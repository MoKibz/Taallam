import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/profile_card.dart';
import '../core/shell/screen_header.dart';
import '../core/side_notice.dart';
import '../core/theme.dart';
import '../l10n/marketplace_strings.dart';
import '../l10n/provider_profile_strings.dart';
import 'provider_profile.dart';

class ProviderEditorLink extends StatefulWidget {
  const ProviderEditorLink({super.key, required this.client});
  final SupabaseClient client;
  @override
  State<ProviderEditorLink> createState() => _ProviderEditorLinkState();
}

class _ProviderEditorLinkState extends State<ProviderEditorLink> {
  late Future<List<dynamic>> listing;
  Future<List<dynamic>> _load() async =>
      await widget.client.rpc('my_provider_profile') as List<dynamic>;
  void _refresh() {
    final next = _load();
    setState(() {
      listing = next;
    });
  }

  @override
  void initState() {
    super.initState();
    listing = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: listing,
    builder: (context, snapshot) {
      final l = ProviderProfileStrings.of(context);
      if (snapshot.hasError) {
        final m = MarketplaceStrings.of(context);
        return TextButton(
          onPressed: _refresh,
          child: Text('${l.edit} · ${m.retry}'),
        );
      }
      if (snapshot.data?.isNotEmpty != true) return const SizedBox.shrink();
      return OutlinedButton.icon(
        icon: const Icon(Icons.storefront_outlined),
        label: Text(l.edit),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProviderEditorScreen(
                client: widget.client,
                profile: Map<String, dynamic>.from(
                  snapshot.data!.single as Map,
                ),
              ),
            ),
          );
          if (mounted) _refresh();
        },
      );
    },
  );
}

class ProviderEditorScreen extends StatefulWidget {
  const ProviderEditorScreen({
    super.key,
    required this.client,
    required this.profile,
  });
  final SupabaseClient client;
  final Map<String, dynamic> profile;
  @override
  State<ProviderEditorScreen> createState() => _ProviderEditorScreenState();
}

const _readingSample = 'demo:reading';
const _revisionSample = 'demo:revision';

class _ProviderEditorScreenState extends State<ProviderEditorScreen> {
  final form = GlobalKey<FormState>();
  final about = TextEditingController();
  final lessons = TextEditingController();
  final qualifications = TextEditingController();
  final price = TextEditingController();
  final currency = TextEditingController();
  final video = TextEditingController();
  bool busy = false;
  late bool published;
  late String videoMode;

  bool get individual => widget.profile['kind'] == 'individual';
  bool get canPublish =>
      !individual ||
      (widget.profile['verified'] == true &&
          qualifications.text.trim() == widget.profile['qualifications']);
  String get code => currency.text.trim().toUpperCase();
  String get source => videoMode == 'link' ? video.text.trim() : videoMode;

  @override
  void initState() {
    super.initState();
    final row = widget.profile;
    about.text = row['description'] as String? ?? '';
    lessons.text = row['lesson_details'] as String? ?? '';
    qualifications.text = row['qualifications'] as String? ?? '';
    currency.text = row['currency'] as String? ?? 'GBP';
    final minor = row['rate_minor'] as int? ?? 0;
    final places = NumberFormat.simpleCurrency(name: code).decimalDigits ?? 2;
    final digits = minor.toString().padLeft(places + 1, '0');
    price.text = places == 0
        ? digits
        : '${digits.substring(0, digits.length - places)}.${digits.substring(digits.length - places)}';
    final sample = row['video_url'] as String? ?? '';
    videoMode = switch (sample) {
      '' || _readingSample || _revisionSample => sample,
      _ => 'link',
    };
    if (videoMode == 'link') video.text = sample;
    published = row['published'] as bool? ?? false;
  }

  @override
  void dispose() {
    for (final c in [about, lessons, qualifications, price, currency, video]) {
      c.dispose();
    }
    super.dispose();
  }

  int? get minorUnits {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) return null;
    final amount = price.text.trim();
    if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(amount)) return null;
    final parts = amount.split(RegExp(r'[.,]'));
    final places = NumberFormat.simpleCurrency(name: code).decimalDigits ?? 2;
    final fraction = parts.length == 2 ? parts.last : '';
    if (fraction.length > places) return null;
    final minor = int.tryParse(parts.first + fraction.padRight(places, '0'));
    return minor != null && minor <= 2147483647 ? minor : null;
  }

  bool _validate({bool forPublish = false}) {
    if (!form.currentState!.validate()) return false;
    if (forPublish && about.text.trim().isEmpty) {
      showSideNotice(
        context,
        ProviderProfileStrings.of(context).needsDescription,
      );
      return false;
    }
    return true;
  }

  Map<String, dynamic> get draft => {
    ...widget.profile,
    'description': about.text.trim(),
    'lesson_details': lessons.text.trim(),
    'qualifications': qualifications.text.trim(),
    'video_url': source,
    'currency': code,
    'rate_minor': minorUnits,
    'published': published,
  };

  void _preview() {
    if (!_validate()) return;
    final data = draft;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: ProviderProfileStrings.of(context).preview,
                  back: true,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(MadrasaSpace.lg),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: ProviderProfileBody(profile: data),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(bool live) async {
    if (busy || !_validate(forPublish: live)) return;
    final l = ProviderProfileStrings.of(context);
    final m = MarketplaceStrings.of(context);
    final changing = live != published;
    if (changing) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(live ? l.publishQuestion : l.unpublishQuestion),
          content: Text(live ? l.publishDetails : l.unpublishDetails),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(m.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(live ? l.publish : l.unpublish),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || busy) return;
    }
    setState(() => busy = true);
    try {
      await widget.client.rpc(
        'save_provider_profile',
        params: {
          'p_description': about.text.trim(),
          'p_lesson_details': lessons.text.trim(),
          'p_qualifications': qualifications.text.trim(),
          'p_video_url': source,
          'p_rate_minor': minorUnits,
          'p_currency': code,
          'p_published': live,
        },
      );
      if (mounted) {
        setState(() => published = live);
        showSideNotice(
          context,
          live
              ? l.savedLive
              : changing
              ? l.unpublished
              : l.savedDraft,
        );
      }
    } catch (_) {
      if (mounted) showSideNotice(context, m.actionFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = ProviderProfileStrings.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              back: true,
              title: l.edit,
              actions: [
                HeaderAction(
                  icon: Icons.visibility_outlined,
                  tooltip: l.preview,
                  onPressed: busy ? null : _preview,
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProfileCard(
                            name: widget.profile['name'] as String? ?? '',
                            detail: [
                              individual ? l.individual : l.madrasa,
                              published ? l.live : l.draft,
                            ].join(' · '),
                            avatar: CircleAvatar(
                              backgroundColor: context.colors.secondSoft,
                              child: Icon(
                                individual
                                    ? Icons.person_outline
                                    : Icons.mosque_outlined,
                                color: context.colors.second,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              '${l.views} · ${widget.profile['view_count'] ?? 0}',
                              style: text.labelLarge,
                            ),
                          ),
                          TextFormField(
                            controller: about,
                            readOnly: busy,
                            minLines: 2,
                            maxLines: 4,
                            maxLength: 4000,
                            decoration: InputDecoration(labelText: l.teaching),
                          ),
                          TextFormField(
                            controller: qualifications,
                            onChanged: individual
                                ? (_) => setState(() {})
                                : null,
                            readOnly: busy,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1200,
                            decoration: InputDecoration(
                              labelText: individual
                                  ? l.teacherQualifications
                                  : l.schoolQualifications,
                            ),
                          ),
                          TextFormField(
                            controller: lessons,
                            readOnly: busy,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1600,
                            decoration: InputDecoration(
                              labelText: l.lessonDetails,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: price,
                                  readOnly: busy,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: (_) => minorUnits == null
                                      ? l.priceInvalid
                                      : null,
                                  decoration: InputDecoration(
                                    labelText: l.price,
                                    errorMaxLines: 3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: currency,
                                  readOnly: busy,
                                  maxLength: 3,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  validator: (_) =>
                                      RegExp(r'^[A-Z]{3}$').hasMatch(code)
                                      ? null
                                      : l.codeInvalid,
                                  decoration: InputDecoration(
                                    labelText: l.currency,
                                    errorMaxLines: 3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: videoMode,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l.changeVideo,
                            ),
                            items: [
                              for (final entry in {
                                '': l.noVideo,
                                'link': l.useLink,
                                _readingSample: l.readingSample,
                                _revisionSample: l.revisionSample,
                              }.entries)
                                DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                            ],
                            onChanged: busy
                                ? null
                                : (mode) {
                                    if (mode != null) {
                                      setState(() => videoMode = mode);
                                    }
                                  },
                          ),
                          if (videoMode == 'link')
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: TextFormField(
                                controller: video,
                                readOnly: busy,
                                keyboardType: TextInputType.url,
                                autocorrect: false,
                                validator: (value) {
                                  final raw = (value ?? '').trim(),
                                      uri = Uri.tryParse(raw);
                                  return raw.length <= 2048 &&
                                          uri != null &&
                                          uri.scheme == 'https' &&
                                          uri.host.isNotEmpty &&
                                          uri.userInfo.isEmpty &&
                                          uri.path.toLowerCase().endsWith(
                                            '.mp4',
                                          )
                                      ? null
                                      : l.linkInvalid;
                                },
                                decoration: InputDecoration(
                                  labelText: l.videoLink,
                                  helperText: l.videoHelp,
                                  helperMaxLines: 3,
                                ),
                              ),
                            ),
                          if (!canPublish)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(l.pendingCheck),
                            ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (published)
                                FilledButton(
                                  onPressed: busy || !canPublish
                                      ? null
                                      : () => _save(true),
                                  child: Text(l.saveChanges),
                                )
                              else ...[
                                FilledButton.tonal(
                                  onPressed: busy ? null : () => _save(false),
                                  child: Text(l.saveDraft),
                                ),
                                if (canPublish)
                                  FilledButton(
                                    onPressed: busy ? null : () => _save(true),
                                    child: Text(l.publish),
                                  ),
                              ],
                              if (published)
                                TextButton(
                                  onPressed: busy ? null : () => _save(false),
                                  child: Text(l.unpublish),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
